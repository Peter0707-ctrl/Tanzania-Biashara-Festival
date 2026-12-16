import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme.dart';
import '../state/tbf_store.dart';
import 'auth_and_lookup_sheets.dart';
import 'booking_flow_sheet.dart';
import 'login_screen.dart';

class AccountTab extends StatelessWidget {
  final TbfStore store;
  const AccountTab({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final s = store.str;
    final profile = store.profile;
    final bookings = store.myBookings;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      children: [
        Text(
          s.tr('Akaunti & Huduma', 'Account & Services', '账户与服务'),
          style: TbfTheme.headingStyle(size: 23),
        ),
        const SizedBox(height: 16),

        // Open Executive Profile Banner (Zero Giant Rectangular Border Box)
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
                color: TbfColors.primary.withValues(alpha: 0.20),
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
                  CircleAvatar(
                    radius: 25,
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                    child: Icon(
                      bookings.isNotEmpty
                          ? Icons.verified_user_rounded
                          : Icons.storefront_rounded,
                      color: TbfColors.mintDot,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile.businessName.isNotEmpty
                              ? profile.businessName
                              : (bookings.isNotEmpty
                                  ? bookings.first.businessName
                                  : s.tr('Mgeni / Mfanyabiashara', 'Guest Exhibitor', '访客/参展商')),
                          style: TbfTheme.headingStyle(size: 19, color: Colors.white),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          bookings.isNotEmpty
                              ? s.tr(
                                  'Mabanda ${bookings.length} yameunganishwa',
                                  '${bookings.length} active booth(s) linked',
                                  '已关联 ${bookings.length} 个展位',
                                )
                              : (profile.isPopulated
                                  ? '${profile.contactPerson} • ${profile.phone}'
                                  : s.tr(
                                      'Akaunti imeingizwa',
                                      'Signed in exhibitor account',
                                      '已登录参展商账户',
                                    )),
                          style: TbfTheme.bodyStyle(
                            size: 12.5,
                            color: Colors.white.withValues(alpha: 0.82),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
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
                      onPressed: () => showPinImportSheet(context, store),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: TbfColors.primary,
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: const StadiumBorder(),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          s.tr('Leta kwa PIN', 'Load PIN Pass', '导入PIN通行证'),
                          style: TbfTheme.bodyStyle(
                            size: 13,
                            weight: FontWeight.w800,
                            color: TbfColors.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => showCompanyProfileSheet(context, store),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        side: BorderSide(color: Colors.white.withValues(alpha: 0.45)),
                        foregroundColor: Colors.white,
                        shape: const StadiumBorder(),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          s.tr('Hariri Kampuni', 'Edit Profile', '编辑资料'),
                          style: TbfTheme.bodyStyle(
                            size: 13,
                            weight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        if (bookings.isNotEmpty) ...[
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${s.exhibitorAccountAllBooths} (${bookings.length})',
                  style: TbfTheme.headingStyle(size: 16.5),
                ),
              ),
              TextButton(
                onPressed: store.signOutExhibitor,
                child: Text(
                  s.tr('Ondoka', 'Clear', '退出'),
                  style: TbfTheme.bodyStyle(size: 12.5, color: TbfColors.danger),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ...bookings.map((b) {
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                boxShadow: TbfColors.softShadow,
              ),
              child: Material(
                color: TbfColors.surface,
                borderRadius: BorderRadius.circular(18),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                onTap: () {
                  store.selectActiveBooking(b.id);
                  store.setTab(1);
                },
                leading: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: TbfColors.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '#${b.boothCode}',
                    style: TbfTheme.bodyStyle(
                      size: 12,
                      weight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                title: Text(
                  b.businessName,
                  style: TbfTheme.bodyStyle(size: 14, weight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${b.id} • ${b.cities.join(", ")}',
                  style: TbfTheme.bodyStyle(size: 11.5, color: TbfColors.muted),
                ),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: b.isPaid ? TbfColors.successBg : TbfColors.warningBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    b.isPaid ? 'PAID' : 'PENDING',
                    style: TbfTheme.bodyStyle(
                      size: 10,
                      weight: FontWeight.w800,
                      color: b.isPaid ? TbfColors.success : TbfColors.warning,
                    ),
                  ),
                ),
                ),
              ),
            );
          }),
          OutlinedButton.icon(
            onPressed: () => showMultiBoothCheckoutSheet(context, store),
            icon: const Icon(Icons.add_business_rounded, size: 18),
            label: Text(s.addAnotherBooth),
          ),
        ],

        const SizedBox(height: 18),

        // Individual Floating Action Rows (Zero Giant Outer Box)
        _ServiceTile(
          icon: Icons.language_rounded,
          title: s.tr('Lugha', 'Language', '语言'),
          trailing: switch (store.lang) {
            'sw' => 'Kiswahili',
            'zh' => '中文',
            _ => 'English',
          },
          onTap: () => _showLanguageDialog(context, store),
        ),
        _ServiceTile(
          icon: Icons.info_outline_rounded,
          title: s.tr('Kuhusu TBF', 'About TBF', '关于展会'),
          onTap: () => _showAboutSheet(context, store),
        ),
        _ServiceTile(
          icon: Icons.handshake_outlined,
          title: s.tr('Wadhamini & Washirika', 'Sponsors & Partners', '合作伙伴'),
          trailing: '${store.sponsorsCount}+',
          onTap: () => _showSponsorsInfo(context, store),
        ),
        _ServiceTile(
          icon: Icons.picture_as_pdf_outlined,
          title: s.tr('Pendekezo Rasmi (PDF)', 'Official Proposal', '官方招商手册'),
          onTap: () async {
            final uri = Uri.parse('https://biasharafestival.co.tz/proposal.html');
            try {
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            } catch (_) {}
          },
        ),
        _ServiceTile(
          icon: Icons.mark_email_read_outlined,
          title: s.tr('Jarida la Biashara', 'Newsletter', '订阅资讯'),
          onTap: () => _showNewsletterSheet(context, store),
        ),
        _ServiceTile(
          icon: Icons.support_agent_rounded,
          title: s.tr('Msaada', 'Support', '客户支持'),
          trailing: '+255 767 053 250',
          onTap: () => _showContactSheet(context, store),
        ),
        _ServiceTile(
          icon: Icons.privacy_tip_outlined,
          title: s.tr('Sera ya Faragha & Masharti', 'Privacy Policy & Terms', '隐私政策与条款'),
          onTap: () => _showPrivacySheet(context, store),
        ),
        _ServiceTile(
          icon: Icons.delete_outline_rounded,
          title: s.tr('Futa Wasifu & Taarifa Zote', 'Delete Profile & Data', '删除资料与本地数据'),
          onTap: () => _showDeleteDataDialog(context, store),
        ),
        _ServiceTile(
          icon: Icons.logout_rounded,
          title: s.tr('Ondoka Kwenye Akaunti', 'Sign Out', '退出登录'),
          onTap: () async {
            await store.signOutExhibitor();
            if (!context.mounted) return;
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => LoginScreen(store: store, fromLaunch: true)),
              (_) => false,
            );
          },
        ),

        const SizedBox(height: 10),
      ],
    );
  }

  void _showPrivacySheet(BuildContext context, TbfStore store) {
    final s = store.str;
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: TbfColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 28 + MediaQuery.paddingOf(ctx).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.tr('Sera ya Faragha & Usalama', 'Privacy Policy & Data Safety', '隐私政策与数据安全'),
              style: TbfTheme.headingStyle(size: 19),
            ),
            const SizedBox(height: 10),
            Text(
              s.tr(
                'Tanzania Biashara Festival hukusanya jina la biashara, mhusika, simu na barua pepe kwa ajili ya kuthibitisha mabanda na malipo ya Selcom pekee. PIN yako inahifadhiwa ndani ya Android Keystore na hatuuzi taarifa zako kwa wahusika wa matangazo.',
                'Tanzania Biashara Festival collects only your business name, contact person, phone number, and email strictly for booth reservation and Selcom payment receipts. Security PINs are encrypted locally on your device, and data is never sold or shared with ad networks.',
                '坦桑尼亚商业节仅收集您的企业名称、联系人、手机号及邮箱用于展位预订和Selcom支付凭证。PIN码在本地加密存储，绝不向第三方广告商出售或共享您的数据。',
              ),
              style: TbfTheme.bodyStyle(size: 13, color: TbfColors.muted, height: 1.45),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => launchUrl(
                Uri.parse('https://biasharafestival.co.tz/privacy.html'),
                mode: LaunchMode.externalApplication,
              ),
              icon: const Icon(Icons.privacy_tip_outlined, size: 17),
              label: Text(s.tr('Soma Sera ya Faragha', 'Read Privacy Policy Online', '查看完整隐私政策')),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => launchUrl(
                Uri.parse('https://biasharafestival.co.tz/terms.html'),
                mode: LaunchMode.externalApplication,
              ),
              icon: const Icon(Icons.description_outlined, size: 17),
              label: Text(s.tr('Soma Masharti ya Matumizi', 'Read Terms of Service', '查看服务条款')),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteDataDialog(BuildContext context, TbfStore store) {
    final s = store.str;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: TbfColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          s.tr('Futa Taarifa Zako?', 'Clear Profile & Data?', '删除所有本地数据？'),
          style: TbfTheme.headingStyle(size: 19),
        ),
        content: Text(
          s.tr(
            'Hii itafuta wasifu wa kampuni na tiketi zilizohifadhiwa kwenye simu hii. Ili kufuta rekodi za seva za malipo pia, unaweza kutuma barua pepe info@biasharafestival.co.tz.',
            'This removes your company profile and saved passes from this device. To erase server booking records as well, tap Request Server Erasure below.',
            '此操作将清除本机保存的企业资料与电子通行证。如需同步删除服务器端记录，请点击下方发送删除请求。',
          ),
          style: TbfTheme.bodyStyle(size: 13, color: TbfColors.muted, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              launchUrl(
                Uri.parse('mailto:info@biasharafestival.co.tz?subject=Data%20Deletion%20Request'),
                mode: LaunchMode.externalApplication,
              );
            },
            child: Text(s.tr('Omba Kufutwa Seva', 'Request Server Erasure', '申请删除服务器数据')),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(s.tr('Ghairi', 'Cancel', '取消')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: TbfColors.danger, minimumSize: const Size(0, 42)),
            onPressed: () async {
              await store.clearAllUserData();
              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();
              if (!context.mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => LoginScreen(store: store, fromLaunch: true)),
                (_) => false,
              );
            },
            child: Text(s.tr('Futa Sasa', 'Clear Now', '立即清除')),
          ),
        ],
      ),
    );
  }

  void _showLanguageDialog(BuildContext context, TbfStore store) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: TbfColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 28 + MediaQuery.paddingOf(ctx).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Select Language / Chagua Lugha', style: TbfTheme.headingStyle(size: 18)),
            const SizedBox(height: 12),
            for (final opt in [
              ('en', 'English (Default)'),
              ('sw', 'Kiswahili (Tanzania)'),
              ('zh', '中文 (Chinese)'),
            ])
              ListTile(
                title: Text(opt.$2, style: TbfTheme.bodyStyle(weight: FontWeight.w600)),
                trailing: store.lang == opt.$1
                    ? const Icon(Icons.check_circle, color: TbfColors.primary)
                    : null,
                onTap: () {
                  store.setLanguage(opt.$1);
                  Navigator.of(ctx).pop();
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showAboutSheet(BuildContext context, TbfStore store) {
    final s = store.str;
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: TbfColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 28 + MediaQuery.paddingOf(ctx).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tanzania Biashara Festival (TBF)', style: TbfTheme.headingStyle(size: 20)),
            const SizedBox(height: 8),
            Text(
              s.tr(
                'Jukwaa la kitaifa linalozunguka mikoa ya Tanzania likiwaunganisha wajasiriamali, SMEs, mabenki, na wawekezaji.',
                'Tanzania’s premier roving trade & investment exhibition connecting entrepreneurs, SMEs, financiers, and institutional partners.',
                '坦桑尼亚国家级巡回贸易投资博览会，连接本土企业家、中小企业、银行与国际投资者。',
              ),
              style: TbfTheme.bodyStyle(size: 13.5, color: TbfColors.muted, height: 1.45),
            ),
            const SizedBox(height: 14),
            Text(
              'info@biasharafestival.co.tz • +255 767 053 250',
              style: TbfTheme.bodyStyle(size: 13, weight: FontWeight.w700, color: TbfColors.primary),
            ),
          ],
        ),
      ),
    );
  }

  void _showSponsorsInfo(BuildContext context, TbfStore store) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: TbfColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 28 + MediaQuery.paddingOf(ctx).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(store.str.becomePartnerTitle, style: TbfTheme.headingStyle(size: 20)),
            const SizedBox(height: 8),
            Text(store.str.becomePartnerDesc, style: TbfTheme.bodyStyle(size: 13, color: TbfColors.muted)),
            const SizedBox(height: 14),
            Row(
              children: [
                Image.asset('assets/images/partner_reliance.png', height: 42),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Reliance Tech Solutions & Regional Partners',
                    style: TbfTheme.bodyStyle(size: 13, weight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  store.setTab(0);
                },
                child: Text(store.str.applyNow),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showNewsletterSheet(BuildContext context, TbfStore store) {
    final s = store.str;
    final emailCtrl = TextEditingController(text: store.profile.email);
    final nameCtrl = TextEditingController(text: store.profile.contactPerson);
    var busy = false;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: TbfColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 28 + MediaQuery.viewInsetsOf(ctx).bottom + MediaQuery.paddingOf(ctx).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(s.tr('Jarida la TBF', 'TBF Newsletter', '订阅展会资讯'), style: TbfTheme.headingStyle(size: 19)),
              const SizedBox(height: 12),
              TextField(controller: nameCtrl, decoration: InputDecoration(labelText: s.tr('Jina', 'Name', '姓名'))),
              const SizedBox(height: 10),
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email Address'),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: busy
                    ? null
                    : () async {
                        setModalState(() => busy = true);
                        try {
                          await store.api.subscribeNewsletter(
                            email: emailCtrl.text.trim(),
                            name: nameCtrl.text.trim(),
                            region: store.selectedCity,
                          );
                          if (!ctx.mounted) return;
                          Navigator.of(ctx).pop();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: TbfColors.primary,
                              content: Text(s.tr('Umejiunga na jarida la TBF!', 'Subscribed!', '订阅成功！')),
                            ),
                          );
                        } catch (e) {
                          setModalState(() => busy = false);
                          if (!ctx.mounted) return;
                          ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.toString())));
                        }
                      },
                child: Text(s.tr('Jiunge', 'Subscribe', '立即订阅')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showContactSheet(BuildContext context, TbfStore store) {
    final s = store.str;
    final nameCtrl = TextEditingController(text: store.profile.contactPerson);
    final phoneCtrl = TextEditingController(text: store.profile.phone);
    final msgCtrl = TextEditingController();
    var busy = false;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: TbfColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 28 + MediaQuery.viewInsetsOf(ctx).bottom + MediaQuery.paddingOf(ctx).bottom),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(s.tr('Msaada wa TBF', 'TBF Support', 'TBF 客户支持'), style: TbfTheme.headingStyle(size: 19)),
                    ),
                    TextButton.icon(
                      onPressed: () => launchUrl(Uri.parse('tel:+255767053250')),
                      icon: const Icon(Icons.call, size: 17, color: TbfColors.primary),
                      label: Text(s.tr('Piga Simu', 'Call', '拨打电话')),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(controller: nameCtrl, decoration: InputDecoration(labelText: s.tr('Jina Kamili', 'Full Name', '全名'))),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone (+255...)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: msgCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(labelText: s.tr('Ujumbe', 'Message', '留言内容')),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: busy
                      ? null
                      : () async {
                          setModalState(() => busy = true);
                          try {
                            await store.api.submitContactMessage(
                              name: nameCtrl.text.trim(),
                              phone: phoneCtrl.text.trim(),
                              email: store.profile.email,
                              type: 'Mobile App Inquiry',
                              message: msgCtrl.text.trim(),
                            );
                            if (!ctx.mounted) return;
                            Navigator.of(ctx).pop();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: TbfColors.primary,
                                content: Text(s.tr('Ujumbe umetumwa!', 'Inquiry sent!', '消息已发送！')),
                              ),
                            );
                          } catch (e) {
                            setModalState(() => busy = false);
                            if (!ctx.mounted) return;
                            ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.toString())));
                          }
                        },
                  child: Text(s.tr('Tuma Ujumbe', 'Send Message', '发送消息')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ServiceTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? trailing;
  final VoidCallback onTap;

  const _ServiceTile({
    required this.icon,
    required this.title,
    this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: TbfColors.softShadow,
      ),
      child: Material(
        color: TbfColors.surface,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          onTap: onTap,
          leading: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: TbfColors.mintTint,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 19, color: TbfColors.primary),
          ),
          title: Text(
            title,
            style: TbfTheme.bodyStyle(size: 14, weight: FontWeight.w600),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (trailing != null)
                Text(
                  trailing!,
                  style: TbfTheme.bodyStyle(size: 12, color: TbfColors.muted),
                ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right_rounded, color: TbfColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
