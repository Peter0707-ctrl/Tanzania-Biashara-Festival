import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../models/tbf_models.dart';
import '../services/platform_bridge.dart';
import '../state/tbf_store.dart';
import '../widgets/tbf_qr_widget.dart';
import 'auth_and_lookup_sheets.dart';
import 'booking_flow_sheet.dart';

class TicketTab extends StatefulWidget {
  final TbfStore store;
  const TicketTab({super.key, required this.store});

  @override
  State<TicketTab> createState() => _TicketTabState();
}

class _TicketTabState extends State<TicketTab> {
  final GlobalKey _passKey = GlobalKey();
  bool _savingPng = false;
  bool _retryingPush = false;
  bool _checkingNow = false;

  Future<void> _checkPaymentNow() async {
    if (_checkingNow) return;
    setState(() => _checkingNow = true);
    try {
      await widget.store.refreshActiveBookingStatus();
      if (!mounted) return;
      final active = widget.store.activeBooking;
      final s = widget.store.str;
      if (active != null && active.isPaid) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: TbfColors.success,
            content: Text(
              s.tr(
                'Malipo yamefaulu! Tiketi yako sasa iko tayari.',
                'Payment confirmed! Your ticket is now ready.',
                '付款成功！您的电子通行证已生成。',
              ),
              style: const TextStyle(color: Colors.white),
            ),
          ),
        );
      } else if (active != null && active.isPaymentFailed) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: TbfColors.danger,
            content: Text(
              widget.store.lastGatewayFeedback ??
                  s.tr(
                    'Muamala umefeli — tiketi haijatolewa.',
                    'Transaction failed — no ticket issued.',
                    '交易失败，未发放通行证。',
                  ),
              style: const TextStyle(color: Colors.white),
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: TbfColors.primary,
            content: Text(
              s.tr(
                'Bado malipo hayajakamilika. Thibitisha USSD push kwenye simu yako.',
                'Payment still pending. Please approve the USSD push on your phone.',
                '付款尚未完成，请在手机上确认付款。',
              ),
              style: const TextStyle(color: Colors.white),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _checkingNow = false);
    }
  }

  String _describeFailure(TbfBooking b, TbfStore store, TbfStrings s) {
    final out = (b.lastPaymentOutcome ?? '').toUpperCase().trim();
    if (out == 'INSUFFICIENT_FUNDS') {
      return s.tr(
        'Salio halitoshi kwenye laini yako ya simu. Ongeza salio au tumia namba nyingine kisha ubook tena.',
        'Insufficient funds on your mobile wallet. Top up or use another number, then book again.',
        '您的移动钱包余额不足，请充值后重新预订。',
      );
    }
    if (out == 'CANCELLED' || b.status.toLowerCase().trim() == 'cancelled') {
      return s.tr(
        'Muamala ulikatishwa au ulihairishwa kwenye simu. Banda limeachiliwa.',
        'Payment prompt was cancelled on your phone. The booth has been released.',
        '付款请求已在手机上取消，展位已释放。',
      );
    }
    if (store.lastGatewayFeedback != null && store.lastGatewayFeedback!.isNotEmpty) {
      return store.lastGatewayFeedback!;
    }
    return s.tr(
      'Muamala umefeli au muda wa dakika 10 umeisha. Tiketi haijatolewa — tafadhali jaribu tena.',
      'Payment failed or the 10-minute checkout window expired. No ticket was issued — please try again.',
      '支付失败或10分钟付款超时，未发放通行证，请重试。',
    );
  }

  Future<void> _downloadPassPng(TbfBooking booking) async {
    if (_savingPng) return;
    setState(() => _savingPng = true);
    try {
      final boundary = _passKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final bytes = byteData.buffer.asUint8List();
      final savedLoc = await PlatformBridge.savePngPass(
        bytes,
        'TBF_Pass_${booking.id}_${booking.boothCode}.png',
      );
      if (!mounted) return;
      final s = widget.store.str;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: TbfColors.primary,
          content: Text(
            s.tr(
              'Pass imehifadhiwa kwenye Gallery (Pictures/BiasharaFestival)!\n$savedLoc',
              'Pass PNG saved to Pictures/BiasharaFestival!\n$savedLoc',
              '通行证PNG已保存至相册！\n$savedLoc',
            ),
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: TbfColors.danger,
          content: Text('Failed to save PNG: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _savingPng = false);
    }
  }

  Future<void> _retryPush(TbfBooking booking) async {
    setState(() => _retryingPush = true);
    try {
      final phone = booking.phone.contains('*') ? widget.store.profile.phone : booking.phone;
      await widget.store.api.retrySelcomPush(
        bookingId: booking.selcomOrderId ?? booking.id,
        phone: phone,
        pin: booking.localPin,
        manageToken: booking.manageToken,
      );
      if (!mounted) return;
      final s = widget.store.str;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: TbfColors.primary,
          content: Text(
            s.tr(
              'USSD Push imetumwa tena! Thibitisha PIN ya mtandao wako.',
              'Selcom payment prompt re-sent! Check your phone.',
              '支付提示已重新发送，请在手机上确认付款。',
            ),
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: TbfColors.warning, content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _retryingPush = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        if (!store.hasAnyTicket) {
          return _EnterpriseEmptyTicketHub(store: store);
        }

        final active = store.activeBooking!;
        final allBooths = store.myBookings;
        final s = store.str;
        final fmt = NumberFormat('#,###');

        return RefreshIndicator(
      color: TbfColors.primary,
      onRefresh: store.refreshActiveBookingStatus,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.tr('Tiketi Yako ya Kidigitali', 'My Booth Ticket', '我的电子展位通行证'),
                      style: TbfTheme.headingStyle(size: 22),
                    ),
                    Text(
                      s.tr(
                        'Mabanda ${allBooths.length} yameunganishwa',
                        '${allBooths.length} booth(s) linked on this device',
                        '当前设备已关联 ${allBooths.length} 个展位',
                      ),
                      style: TbfTheme.bodyStyle(size: 12.5, color: TbfColors.muted),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => showMultiBoothCheckoutSheet(context, store),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                icon: const Icon(Icons.add_business_rounded, size: 16),
                label: Text(s.tr('+ Banda', '+ Booth', '+ 展位')),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Multi-Business / Multi-Booth Switcher Strip
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: allBooths.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final item = allBooths[idx];
                final isSelected = item.id == active.id;
                return ChoiceChip(
                  selected: isSelected,
                  selectedColor: TbfColors.primary,
                  backgroundColor: TbfColors.surface,
                  side: BorderSide.none,
                  label: Text(
                    '#${item.boothCode} • ${item.businessName}',
                    style: TbfTheme.bodyStyle(
                      size: 12,
                      weight: FontWeight.w700,
                      color: isSelected ? Colors.white : TbfColors.ink,
                    ),
                  ),
                  onSelected: (_) => store.selectActiveBooking(item.id),
                );
              },
            ),
          ),

          const SizedBox(height: 14),

          // Apple-Wallet / Perforated Digital Pass
          RepaintBoundary(
            key: _passKey,
            child: Container(
              decoration: BoxDecoration(
                color: TbfColors.surface,
                borderRadius: BorderRadius.circular(26),
                boxShadow: TbfColors.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF0E7D79), TbfColors.primaryDark],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'TANZANIA BIASHARA FESTIVAL',
                                style: TbfTheme.bodyStyle(
                                  size: 10.5,
                                  weight: FontWeight.w700,
                                  color: Colors.white.withValues(alpha: 0.78),
                                ).copyWith(letterSpacing: 1.2),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                active.businessName,
                                style: TbfTheme.headingStyle(
                                  size: 21,
                                  color: Colors.white,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                          decoration: BoxDecoration(
                            color: active.isPaid
                                ? TbfColors.mintDot
                                : active.isPaymentFailed
                                    ? TbfColors.dangerBg
                                    : TbfColors.warningBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            active.isPaid
                                ? s.tr('IMELIPIWA', 'PAID & VERIFIED', '已支付认证')
                                : active.isPaymentFailed
                                    ? s.tr('MUAMALA UMEFELI', 'PAYMENT FAILED', '支付失败')
                                    : s.tr('INASUBIRI MALIPO', 'AWAITING PAYMENT', '等待付款'),
                            style: TbfTheme.bodyStyle(
                              size: 10.5,
                              weight: FontWeight.w800,
                              color: active.isPaid
                                  ? TbfColors.primaryDark
                                  : active.isPaymentFailed
                                      ? TbfColors.danger
                                      : TbfColors.warning,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Perforation Notch Divider
                  SizedBox(
                    height: 22,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          child: Row(
                            children: List.generate(
                              26,
                              (_) => Expanded(
                                child: Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 2),
                                  height: 1.4,
                                  color: TbfColors.border,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: -11,
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: const BoxDecoration(
                              color: TbfColors.background,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        Positioned(
                          right: -11,
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: const BoxDecoration(
                              color: TbfColors.background,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                    child: Column(
                      children: [
                        if (active.isPaid) ...[
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                            decoration: BoxDecoration(
                              color: TbfColors.successBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.check_circle_rounded, color: TbfColors.success, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    s.tr(
                                      'Malipo yamefaulu! Tiketi yako iko tayari.',
                                      'Payment Successful! Your Booth Pass is ready.',
                                      '付款成功！您的电子展位通行证已激活。',
                                    ),
                                    style: TbfTheme.bodyStyle(
                                      size: 12.5,
                                      weight: FontWeight.w600,
                                      color: TbfColors.primaryDark,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              TbfQrCode(data: active.qrPayload, size: 120),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: TbfColors.mintTint,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        '#${active.boothCode}',
                                        style: TbfTheme.headingStyle(
                                          size: 17,
                                          color: TbfColors.primary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      s.tr('Kumbukumbu', 'Booking Ref', '预订编号'),
                                      style: TbfTheme.bodyStyle(size: 11, color: TbfColors.muted),
                                    ),
                                    Text(
                                      active.id,
                                      style: TbfTheme.bodyStyle(size: 14, weight: FontWeight.w800),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      s.tr('Kiasi', 'Amount', '金额'),
                                      style: TbfTheme.bodyStyle(size: 11, color: TbfColors.muted),
                                    ),
                                    Text(
                                      'TZS ${fmt.format(active.totalAmount)}',
                                      style: TbfTheme.headingStyle(size: 17, color: TbfColors.primary),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ] else ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: active.isPaymentFailed ? TbfColors.dangerBg : TbfColors.warningBg,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Column(
                              children: [
                                if (active.isPaymentFailed)
                                  const Icon(Icons.cancel_rounded, color: TbfColors.danger, size: 42)
                                else
                                  const SizedBox(
                                    width: 34,
                                    height: 34,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 3,
                                      color: TbfColors.warning,
                                    ),
                                  ),
                                const SizedBox(height: 10),
                                Text(
                                  active.isPaymentFailed
                                      ? s.tr(
                                          'Muamala Umefeli — Tiketi Haijatolewa',
                                          'Transaction Failed — No Ticket Issued',
                                          '交易失败 — 未发放电子通行证',
                                        )
                                      : s.tr(
                                          'Inasubiri Malipo — Tiketi Bado Haijatolewa',
                                          'Awaiting Payment — Ticket Locked Until Paid',
                                          '等待付款 — 付款成功后自动解锁通行证',
                                        ),
                                  textAlign: TextAlign.center,
                                  style: TbfTheme.headingStyle(
                                    size: 15.5,
                                    color: active.isPaymentFailed ? TbfColors.danger : TbfColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  active.isPaymentFailed
                                      ? _describeFailure(active, store, s)
                                      : (store.lastGatewayFeedback ??
                                          s.tr(
                                            'Thibitisha USSD push kwenye simu yako (${active.paymentMethod}). Tiketi yenye QR itatokea mara tu malipo yakithibitishwa.',
                                            'Approve the Selcom prompt on your phone (${active.paymentMethod}). Your QR pass will unlock automatically once payment is confirmed.',
                                            '请在您的手机（${active.paymentMethod}）上确认付款。确认成功后二维码通行证将自动生成。',
                                          )),
                                  textAlign: TextAlign.center,
                                  style: TbfTheme.bodyStyle(
                                    size: 12.5,
                                    color: active.isPaymentFailed ? TbfColors.danger : TbfColors.inkSoft,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.78),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '#${active.boothCode} • ${active.id} • TZS ${fmt.format(active.totalAmount)}',
                                    style: TbfTheme.bodyStyle(
                                      size: 12,
                                      weight: FontWeight.w700,
                                      color: TbfColors.ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        _TicketDetailRow(label: s.tr('Sekta', 'Sector', '行业'), value: active.sector),
                        const SizedBox(height: 7),
                        _TicketDetailRow(label: s.tr('Mkoa / Mikoa', 'City / Tour', '城市'), value: active.cities.join(', ')),
                        const SizedBox(height: 7),
                        _TicketDetailRow(label: s.tr('Mhusika', 'Exhibitor', '联系人'), value: active.contactPerson),
                        const SizedBox(height: 7),
                        _TicketDetailRow(
                          label: s.tr('Hali ya Malipo', 'Payment Status', '付款状态'),
                          value: active.isPaid
                              ? s.tr('Imethibitishwa (PAID)', 'Selcom Confirmed (PAID)', '已完成支付')
                              : active.isPaymentFailed
                                  ? s.tr('Muamala Umefeli', 'Failed / Cancelled', '支付失败或已取消')
                                  : s.tr('Inasubiri USSD / Malipo', 'Checking Selcom • Pending', '等待支付确认'),
                          valueColor: active.isPaid
                              ? TbfColors.success
                              : active.isPaymentFailed
                                  ? TbfColors.danger
                                  : TbfColors.warning,
                        ),
                        if (active.isPaid && active.localPin != null && active.localPin!.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                            decoration: BoxDecoration(
                              color: TbfColors.background,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.vpn_key_rounded, size: 18, color: TbfColors.primary),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    s.tr('PIN ya Usalama (6-Digit)', '6-Digit Security PIN', '6位安全PIN码'),
                                    style: TbfTheme.bodyStyle(size: 12, color: TbfColors.muted),
                                  ),
                                ),
                                Text(
                                  active.localPin!,
                                  style: TbfTheme.headingStyle(size: 18, color: TbfColors.primary),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          if (active.isPaid)
            ElevatedButton.icon(
              onPressed: _savingPng ? null : () => _downloadPassPng(active),
              icon: _savingPng
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.download_rounded, size: 20),
              label: Text(s.savePassPng),
            )
          else if (active.isPaymentFailed) ...[
            ElevatedButton.icon(
              onPressed: () => showMultiBoothCheckoutSheet(context, store),
              icon: const Icon(Icons.refresh_rounded, size: 19),
              label: Text(s.tr('Jaribu Kubook Tena  →', 'Book Booth Again  →', '重新预订展位  →')),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => store.dismissBooking(active.id),
              child: Text(
                s.tr('Ondoa Taarifa Hii', 'Dismiss Failed Notice', '清除失败记录'),
                style: TbfTheme.bodyStyle(size: 13, weight: FontWeight.w600, color: TbfColors.muted),
              ),
            ),
          ] else ...[
            ElevatedButton.icon(
              onPressed: _checkingNow ? null : _checkPaymentNow,
              icon: _checkingNow
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.verified_outlined, size: 19),
              label: Text(s.tr('Angalia Hali ya Malipo Sasa', 'Check Payment Status Now', '立即核验付款状态')),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _retryingPush ? null : () => _retryPush(active),
                    icon: const Icon(Icons.phonelink_ring_rounded, size: 17),
                    label: Text(s.tr('Tuma Prompt Tena', 'Retry USSD Push', '重发支付请求')),
                  ),
                ),
                const SizedBox(width: 10),
                if (active.selcomGatewayUrl != null && active.selcomGatewayUrl!.isNotEmpty)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        final uri = Uri.tryParse(active.selcomGatewayUrl!);
                        if (uri != null) {
                          launchUrl(uri, mode: LaunchMode.externalApplication);
                        }
                      },
                      icon: const Icon(Icons.open_in_new_rounded, size: 17),
                      label: Text(s.tr('Lipa Mtandaoni', 'Pay Link', '在线支付')),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => store.cancelBooking(active),
              child: Text(
                s.tr('Ghairi Booking Hii', 'Cancel Unpaid Reservation', '取消未付款预订'),
                style: TbfTheme.bodyStyle(
                  size: 13,
                  weight: FontWeight.w600,
                  color: TbfColors.danger,
                ),
              ),
            ),
          ],

          const SizedBox(height: 12),

          OutlinedButton.icon(
            onPressed: () => showMultiBoothCheckoutSheet(context, store),
            icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
            label: Text(s.addAnotherBooth),
          ),
          const SizedBox(height: 12),

          InkWell(
            onTap: () => store.setTab(2),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: TbfColors.surface,
                borderRadius: BorderRadius.circular(20),
                boxShadow: TbfColors.softShadow,
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: TbfColors.mintTint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.store_mall_directory_rounded, color: TbfColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${s.exhibitorAccountAllBooths} (${allBooths.length})',
                          style: TbfTheme.headingStyle(size: 15),
                        ),
                        Text(
                          s.tr(
                            'Dhibiti biashara zako zote au ongeza banda jingine.',
                            'Manage all your booths or add another business.',
                            '管理全部企业展位或预订新展位。',
                          ),
                          style: TbfTheme.bodyStyle(size: 12, color: TbfColors.muted),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: TbfColors.muted),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),
        ],
      ),
        );
      },
    );
  }
}

class _TicketDetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _TicketDetailRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 4,
          child: Text(
            label,
            style: TbfTheme.bodyStyle(size: 12.5, color: TbfColors.muted),
          ),
        ),
        Expanded(
          flex: 6,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TbfTheme.bodyStyle(
              size: 12.5,
              weight: FontWeight.w700,
              color: valueColor ?? TbfColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}

/// Enterprise Passes & Package Hub (NO clutter wall of 60 numbered grid boxes on main tab!).
class _EnterpriseEmptyTicketHub extends StatelessWidget {
  final TbfStore store;
  const _EnterpriseEmptyTicketHub({required this.store});

  @override
  Widget build(BuildContext context) {
    final s = store.str;
    final fmt = NumberFormat('#,###');

    return RefreshIndicator(
      color: TbfColors.primary,
      onRefresh: store.refreshPublicData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.tr('Tiketi & Mabanda', 'Passes & Booths', '通行证与展位'),
                      style: TbfTheme.headingStyle(size: 23),
                    ),
                    Text(
                      s.tr(
                        'Chagua kifurushi au fungua tiketi kwa PIN',
                        'Select a package or unlock with PIN',
                        '选择展位套餐或使用PIN码找回通行证',
                      ),
                      style: TbfTheme.bodyStyle(size: 12.5, color: TbfColors.muted),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () => showPinImportSheet(context, store),
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                  decoration: BoxDecoration(
                    color: TbfColors.surface,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: TbfColors.softShadow,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.key_rounded, size: 15, color: TbfColors.primary),
                      const SizedBox(width: 5),
                      Text(
                        s.findWithPin,
                        style: TbfTheme.bodyStyle(
                          size: 12,
                          weight: FontWeight.w700,
                          color: TbfColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Apple Wallet Empty Pass Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0E7D79), TbfColors.primaryDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: TbfColors.primary.withValues(alpha: 0.22),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.qr_code_2_rounded, color: TbfColors.mintDot, size: 26),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.tr('Hujabook Banda Bado', 'No Active Exhibitor Pass', '暂无有效参展证'),
                            style: TbfTheme.headingStyle(size: 18, color: Colors.white),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            s.tr(
                              'Book banda 1–5 au pakua tiketi yako ya website hapa.',
                              'Reserve 1–5 booths or load your web pass using PIN.',
                              '预订1至5个展位，或通过PIN码导入网页端通行证。',
                            ),
                            style: TbfTheme.bodyStyle(
                              size: 12,
                              color: Colors.white.withValues(alpha: 0.82),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => showMultiBoothCheckoutSheet(context, store),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: TbfColors.primary,
                          minimumSize: const Size(0, 44),
                          shape: const StadiumBorder(),
                        ),
                        child: Text(
                          s.tr('+ Hifadhi Banda', '+ Reserve Booth', '+ 立即预订展位'),
                          style: TbfTheme.bodyStyle(
                            size: 13,
                            weight: FontWeight.w800,
                            color: TbfColors.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton(
                      onPressed: () => showPinImportSheet(context, store),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        side: BorderSide(color: Colors.white.withValues(alpha: 0.45)),
                        foregroundColor: Colors.white,
                        shape: const StadiumBorder(),
                      ),
                      child: Text(s.tr('Nina PIN', 'Have PIN', '我有PIN码')),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Target Cities Horizontal Pill Strip (clean, NO clunky boxed Dropdown)
          if (store.regions.isNotEmpty) ...[
            Text(
              s.tr('Chagua Mkoa wa Maonyesho', 'Target Exhibition City', '选择巡展城市'),
              style: TbfTheme.headingStyle(size: 16.5),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: store.regions.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final r = store.regions[idx];
                  final active = r.name == store.selectedCity;
                  final avail = (r.totalBooths - r.bookedBooths).clamp(0, r.totalBooths);
                  return InkWell(
                    onTap: () => store.setSelectedCity(r.name),
                    borderRadius: BorderRadius.circular(999),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
                      decoration: BoxDecoration(
                        color: active ? TbfColors.primary : TbfColors.surface,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: TbfColors.softShadow,
                      ),
                      child: Row(
                        children: [
                          Text(
                            r.name,
                            style: TbfTheme.bodyStyle(
                              size: 12.5,
                              weight: FontWeight.w700,
                              color: active ? Colors.white : TbfColors.ink,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: active ? Colors.white.withValues(alpha: 0.18) : TbfColors.mintTint,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '$avail',
                              style: TbfTheme.bodyStyle(
                                size: 10.5,
                                weight: FontWeight.w800,
                                color: active ? Colors.white : TbfColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
          ],

          // 4 Executive Package Tier Cards (replaces ugly wall of 60 numbered grid boxes!)
          Text(
            s.tr('Vifurushi vya Mabanda (1–5 Mabanda)', 'Exhibition Packages', '展位套餐选择'),
            style: TbfTheme.headingStyle(size: 17.5),
          ),
          const SizedBox(height: 10),

          ...kTbfZones.map((zone) {
            final pkg = store.packageForPrefix(zone.prefix);
            final icon = switch (zone.prefix) {
              'SME' => Icons.rocket_launch_outlined,
              'FOOD' => Icons.restaurant_menu_rounded,
              'A' => Icons.workspace_premium_outlined,
              _ => Icons.storefront_rounded,
            };
            final takenCount = store
                .bookedOrHeldCodesForCity(store.selectedCity)
                .where((c) => c.startsWith('${zone.prefix}-'))
                .length;
            final openCount = (zone.count - takenCount).clamp(0, zone.count);

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: TbfColors.surface,
                borderRadius: BorderRadius.circular(22),
                boxShadow: TbfColors.cardShadow,
              ),
              child: InkWell(
                onTap: () {
                  store.setSelectedZone(zone.prefix);
                  showMultiBoothCheckoutSheet(context, store, initialZone: zone.prefix);
                },
                borderRadius: BorderRadius.circular(22),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: TbfColors.mintTint,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Icon(icon, color: TbfColors.primary, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              pkg.localizedName(store.lang),
                              style: TbfTheme.headingStyle(size: 15.5),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Zone ${zone.prefix} • $openCount ${s.tr("wazi", "open", "空余")}',
                              style: TbfTheme.bodyStyle(size: 12, color: TbfColors.muted),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'TZS ${fmt.format(pkg.price)}',
                            style: TbfTheme.headingStyle(size: 15.5, color: TbfColors.primary),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: TbfColors.primary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              s.tr('Chagua ->', 'Select ->', '选择 ->'),
                              style: TbfTheme.bodyStyle(
                                size: 11,
                                weight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),

          const SizedBox(height: 6),
        ],
      ),
    );
  }
}
