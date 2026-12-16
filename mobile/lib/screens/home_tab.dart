import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/tbf_models.dart';
import '../state/tbf_store.dart';
import '../widgets/language_pill.dart';
import 'auth_and_lookup_sheets.dart';
import 'booking_flow_sheet.dart';

class HomeTab extends StatelessWidget {
  final TbfStore store;
  const HomeTab({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final s = store.str;
    final dest = store.destination;
    final company = store.profile.businessName.trim();
    final upcomingEvent = store.announcements.isNotEmpty ? store.announcements.first : null;

    final upcomingCity = (dest != null && dest.regionId != 'tba')
        ? dest.localizedRegion(store.lang)
        : s.tr('Arusha & Dar es Salaam Tour', 'Arusha • Upcoming Investment Stop', '阿鲁沙 • 即将举办投资博览会');
    final upcomingVenue = (dest != null && dest.regionId != 'tba')
        ? dest.localizedVenue(store.lang)
        : s.tr('Usajili wa Biashara & Mabanda Mikoani', 'Vendor Booth Registration & Booking for Regional Tour Now Open', '全国巡回展位登记与预订现已全面开放');
    final upcomingDates = dest?.localizedDates(store.lang) ?? s.tr('Tarehe Zitatangazwa', 'Official Dates To Be Announced Soon', '官方正式展期即将发布');

    return RefreshIndicator(
      color: TbfColors.primary,
      onRefresh: store.refreshPublicData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
        children: [
          // 1. Clean Light Header matching Image 1
          Row(
            children: [
              const _TbfPrismMark(size: 30),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      company.isNotEmpty ? company : 'Biashara Festival',
                      style: TbfTheme.headingStyle(size: 21),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (company.isNotEmpty)
                      Text(
                        'Biashara Festival',
                        style: TbfTheme.bodyStyle(size: 11, color: TbfColors.muted),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TbfLanguagePill(store: store),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: TbfColors.mintTint,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: TbfColors.mintDot,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      dest?.localizedRegion(store.lang) ?? s.tr('Mkoa Utatangazwa', 'Host Region To Be Announced', '首站举办省份即将公布'),
                      style: TbfTheme.bodyStyle(
                        size: 11.5,
                        weight: FontWeight.w600,
                        color: TbfColors.primaryDark,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          // 2. UPCOMING EVENT (No emerald green form box)
          Row(
            children: [
              Expanded(
                child: Text(
                  s.tr('Tukio Lijalo', 'Upcoming Event', '即将举办'),
                  style: TbfTheme.headingStyle(size: 18.5),
                ),
              ),
              InkWell(
                onTap: () => showPinImportSheet(context, store),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.pin_drop_outlined, size: 14, color: TbfColors.primary),
                      const SizedBox(width: 4),
                      Text(
                        s.findWithPin,
                        style: TbfTheme.bodyStyle(
                          size: 12.5,
                          weight: FontWeight.w600,
                          color: TbfColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: TbfColors.surface,
              borderRadius: BorderRadius.circular(24),
              boxShadow: TbfColors.cardShadow,
            ),
            child: Stack(
              children: [
                Positioned(
                  right: 12,
                  top: 38,
                  child: Icon(
                    Icons.landscape_outlined,
                    size: 96,
                    color: TbfColors.primary.withValues(alpha: 0.07),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: TbfColors.mintTint,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.calendar_today_rounded, size: 13, color: TbfColors.primary),
                                const SizedBox(width: 6),
                                Text(
                                  upcomingDates,
                                  style: TbfTheme.bodyStyle(
                                    size: 11.5,
                                    weight: FontWeight.w600,
                                    color: TbfColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: TbfColors.successBg,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${store.totalOpenBooths} ${s.tr("wazi", "open", "空余")}',
                              style: TbfTheme.bodyStyle(
                                size: 11,
                                weight: FontWeight.w600,
                                color: TbfColors.primaryDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        upcomingCity,
                        style: TbfTheme.headingStyle(size: 19.5),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        upcomingEvent?.localizedTitle(store.lang) ?? upcomingVenue,
                        style: TbfTheme.bodyStyle(size: 13.5, color: TbfColors.muted, height: 1.4),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // 3. BOOK NOW BUTTON DIRECTLY BELOW UPCOMING EVENT
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => showMultiBoothCheckoutSheet(context, store),
              style: ElevatedButton.styleFrom(
                backgroundColor: TbfColors.primary,
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
                minimumSize: const Size(0, 52),
              ),
              icon: const Icon(Icons.storefront_rounded, size: 19),
              label: Text(
                s.tr('Weka Nafasi Sasa  →', 'Book Now  →', '立即预订  →'),
                style: TbfTheme.headingStyle(
                  size: 15.5,
                  weight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // 4. BECOME A SPONSOR (SAME DESIGN)
          InkWell(
            onTap: () => _showPartnerSheet(context, store),
            borderRadius: BorderRadius.circular(22),
            child: Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: TbfColors.surface,
                borderRadius: BorderRadius.circular(22),
                boxShadow: TbfColors.cardShadow,
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: TbfColors.mintTint,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: TbfColors.mintDot.withValues(alpha: 0.35),
                        width: 2,
                      ),
                    ),
                    child: const Icon(Icons.handshake_outlined, color: TbfColors.primary, size: 21),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.tr('Kuwa Mdhamini', 'Become a Sponsor', '成为赞助商'),
                          style: TbfTheme.headingStyle(size: 16),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.tr(
                            'Udhamini wa mikoa & majukwaa ya B2B',
                            'Sponsor regional tours & B2B events...',
                            '赞助各省巡展与B2B商务峰会',
                          ),
                          style: TbfTheme.bodyStyle(size: 12.5, color: TbfColors.muted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 10),
                    decoration: const BoxDecoration(
                      color: TbfColors.primary,
                      borderRadius: BorderRadius.all(Radius.circular(999)),
                    ),
                    child: Text(
                      s.applyNow,
                      style: TbfTheme.bodyStyle(
                        size: 13,
                        weight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // 5. WHAT'S NEW WITH PHOTOS ("whats new alafu uweke vipicha")
          Row(
            children: [
              Expanded(
                child: Text(
                  s.tr('Mambo Mapya', "What's New", '最新动态'),
                  style: TbfTheme.headingStyle(size: 18.5),
                ),
              ),
              InkWell(
                onTap: () => _showUpdatesSheet(context, store, store.announcements),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                  child: Text(
                    s.tr('Yote  →', 'See All  →', '全部  →'),
                    style: TbfTheme.bodyStyle(
                      size: 12.5,
                      weight: FontWeight.w600,
                      color: TbfColors.primary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 228,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _buildWhatsNewItems(store).length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, idx) {
                final item = _buildWhatsNewItems(store)[idx];
                return InkWell(
                  onTap: () => _showPhotoStorySheet(context, store, item),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 242,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: TbfColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: TbfColors.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Stack(
                          children: [
                            Image.asset(
                              item.assetPath,
                              width: 242,
                              height: 122,
                              fit: BoxFit.cover,
                            ),
                            Positioned(
                              left: 10,
                              top: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.56),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  item.tag,
                                  style: TbfTheme.bodyStyle(
                                    size: 10.5,
                                    weight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(13, 10, 13, 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: TbfTheme.headingStyle(size: 14.5),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.summary,
                                style: TbfTheme.bodyStyle(
                                  size: 12,
                                  color: TbfColors.muted,
                                  height: 1.35,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  List<_WhatsNewItem> _buildWhatsNewItems(TbfStore store) {
    final s = store.str;
    const assets = [
      'assets/images/african_market_stalls.jpg',
      'assets/images/african_crafts_stalls.jpg',
      'assets/images/market_tents_aisle.jpg',
      'assets/images/biz1.jpg',
    ];
    final items = <_WhatsNewItem>[];
    for (var i = 0; i < store.announcements.length && items.length < 4; i++) {
      final ann = store.announcements[i];
      items.add(
        _WhatsNewItem(
          assetPath: assets[i % assets.length],
          tag: ann.localizedCategory(store.lang),
          title: ann.localizedTitle(store.lang),
          summary: ann.localizedSummary(store.lang),
        ),
      );
    }
    final defaults = [
      _WhatsNewItem(
        assetPath: 'assets/images/african_market_stalls.jpg',
        tag: s.tr('Mabanda', 'Exhibitors', '展位动态'),
        title: s.tr('Maandalizi ya Mabanda Dar & Arusha', 'Dar & Arusha Pavilion Setup Open', '达市与阿鲁沙展区筹备开启'),
        summary: s.tr(
          'Hifadhi hadi mabanda 5 kwa biashara zako na upate QR pass papo hapo.',
          'Reserve up to 5 booths across your companies with instant QR pass.',
          '单次最多预订5个展位，即刻生成电子二维码通行证。',
        ),
      ),
      _WhatsNewItem(
        assetPath: 'assets/images/african_crafts_stalls.jpg',
        tag: s.tr('SME Zone', 'SME Pavilion', '中小企业'),
        title: s.tr('Majukwaa ya Wajasiriamali & Biashara', 'SME Showcase & Regional Trade Fair', '中小企业品牌与手工艺展区'),
        summary: s.tr(
          'Kukutana na wanunuzi wa jumla, benki, na washirika wa kibiashara.',
          'Connect directly with bulk buyers, investors, and banking partners.',
          '直面大宗采购商、投资人与银行合作伙伴。',
        ),
      ),
      _WhatsNewItem(
        assetPath: 'assets/images/market_tents_aisle.jpg',
        tag: s.tr('Matembezi', 'Festival Tour', '巡展风采'),
        title: s.tr('Mikoa 6 ya Biashara Festival', '6-City National Business Expo Tour', '全国6大城市商业博览巡展'),
        summary: s.tr(
          'Dar es Salaam, Mwanza, Arusha, Dodoma, Mbeya na Zanzibar.',
          'Dar es Salaam, Mwanza, Arusha, Dodoma, Mbeya & Zanzibar stops.',
          '覆盖达累斯萨拉姆、姆万扎、阿鲁沙、多多马等六大城市。',
        ),
      ),
      _WhatsNewItem(
        assetPath: 'assets/images/biz1.jpg',
        tag: s.tr('Malipo', 'Selcom Pay', '便捷支付'),
        title: s.tr('Lipa Haraka kwa M-Pesa, Yas & Airtel', 'Instant Mobile & Bank Checkout', '支持移动钱包与银行即时支付'),
        summary: s.tr(
          'Risiti na namba ya siri ya banda vinathibitishwa kiotomatiki.',
          'Instant payment verification with live booking confirmation.',
          '系统自动核验付款并即时激活参展通行证。',
        ),
      ),
    ];
    for (final d in defaults) {
      if (items.length >= 4) break;
      final exists = items.any((x) => x.title.toLowerCase() == d.title.toLowerCase());
      if (!exists) items.add(d);
    }
    return items;
  }

  void _showPhotoStorySheet(BuildContext context, TbfStore store, _WhatsNewItem item) {
    final s = store.str;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: TbfColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              child: Image.asset(
                item.assetPath,
                height: 210,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 28 + MediaQuery.paddingOf(ctx).bottom),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: TbfColors.mintTint,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      item.tag,
                      style: TbfTheme.bodyStyle(
                        size: 11.5,
                        weight: FontWeight.w600,
                        color: TbfColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(item.title, style: TbfTheme.headingStyle(size: 19)),
                  const SizedBox(height: 8),
                  Text(
                    item.summary,
                    style: TbfTheme.bodyStyle(size: 14, color: TbfColors.muted, height: 1.45),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        showMultiBoothCheckoutSheet(context, store);
                      },
                      style: ElevatedButton.styleFrom(
                        shape: const StadiumBorder(),
                        minimumSize: const Size(0, 48),
                      ),
                      icon: const Icon(Icons.storefront_rounded, size: 18),
                      label: Text(
                        s.tr('Weka Nafasi Sasa  →', 'Book Now  →', '立即预订  →'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showUpdatesSheet(BuildContext context, TbfStore store, List<TbfAnnouncement> announcements) {
    final s = store.str;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: TbfColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        builder: (_, scrollCtrl) => Padding(
          padding: EdgeInsets.fromLTRB(20, 14, 20, 28 + MediaQuery.paddingOf(ctx).bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: TbfColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(s.officialUpdates, style: TbfTheme.headingStyle(size: 20)),
              const SizedBox(height: 12),
              Expanded(
                child: announcements.isEmpty
                    ? Center(
                        child: Text(
                          s.tr('Hakuna matangazo mapya kwa sasa.', 'No updates available yet.', '暂无新公告。'),
                          style: TbfTheme.bodyStyle(color: TbfColors.muted),
                        ),
                      )
                    : ListView.separated(
                        controller: scrollCtrl,
                        itemCount: announcements.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, idx) {
                          final ann = announcements[idx];
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: TbfColors.background,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ann.localizedCategory(store.lang),
                                  style: TbfTheme.bodyStyle(
                                    size: 10.5,
                                    weight: FontWeight.w700,
                                    color: TbfColors.primary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  ann.localizedTitle(store.lang),
                                  style: TbfTheme.headingStyle(size: 15.5),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  ann.localizedSummary(store.lang),
                                  style: TbfTheme.bodyStyle(
                                    size: 12.5,
                                    color: TbfColors.muted,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPartnerSheet(BuildContext context, TbfStore store) {
    final orgCtrl = TextEditingController();
    final contactCtrl = TextEditingController(text: store.profile.contactPerson);
    final phoneCtrl = TextEditingController(text: store.profile.phone);
    final emailCtrl = TextEditingController(text: store.profile.email);
    var tier = 'Gold Partner';
    var busy = false;
    String? errorMsg;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final s = store.str;
          return Container(
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              30 + MediaQuery.viewInsetsOf(ctx).bottom + MediaQuery.paddingOf(ctx).bottom,
            ),
            decoration: const BoxDecoration(
              color: TbfColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(s.becomePartnerTitle, style: TbfTheme.headingStyle(size: 20)),
                  const SizedBox(height: 6),
                  Text(s.becomePartnerDesc, style: TbfTheme.bodyStyle(size: 13, color: TbfColors.muted)),
                  const SizedBox(height: 14),
                  TextField(
                    controller: orgCtrl,
                    decoration: InputDecoration(
                      labelText: s.tr('Jina la Taasisi / Kampuni', 'Organization / Brand Name', '机构/企业名称'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: tier,
                    items: const [
                      DropdownMenuItem(value: 'Platinum Partner', child: Text('Platinum Partner')),
                      DropdownMenuItem(value: 'Gold Partner', child: Text('Gold Partner')),
                      DropdownMenuItem(value: 'Banking & FinTech Sponsor', child: Text('Banking & FinTech Sponsor')),
                      DropdownMenuItem(value: 'Regional Media Partner', child: Text('Regional Media Partner')),
                    ],
                    onChanged: (v) {
                      if (v != null) setModalState(() => tier = v);
                    },
                    decoration: InputDecoration(
                      labelText: s.tr('Ngazi ya Udhamini', 'Partnership Tier', '合作赞助级别'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: contactCtrl,
                    decoration: InputDecoration(
                      labelText: s.tr('Jina la Mhusika', 'Contact Person', '联系人'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Phone (+255...)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email Address'),
                  ),
                  if (errorMsg != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      errorMsg!,
                      style: TbfTheme.bodyStyle(size: 12.5, color: TbfColors.danger),
                    ),
                  ],
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: busy
                        ? null
                        : () async {
                            setModalState(() {
                              busy = true;
                              errorMsg = null;
                            });
                            try {
                              await store.api.submitSponsor(
                                organization: orgCtrl.text.trim(),
                                contactName: contactCtrl.text.trim(),
                                phone: phoneCtrl.text.trim(),
                                email: emailCtrl.text.trim(),
                                tier: tier,
                                targetRegions: store.selectedCity,
                              );
                              if (!ctx.mounted) return;
                              Navigator.of(ctx).pop();
                              await store.refreshPublicData();
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: TbfColors.primary,
                                  content: Text(
                                    s.tr(
                                      'Maombi ya ushirika yamepokelewa!',
                                      'Partner application submitted!',
                                      '合作伙伴申请已提交！',
                                    ),
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ),
                              );
                            } catch (e) {
                              setModalState(() => errorMsg = e.toString());
                            } finally {
                              if (ctx.mounted) setModalState(() => busy = false);
                            }
                          },
                    child: busy
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : Text(s.tr('Tuma Maombi ya Ushirika', 'Submit Application', '提交申请')),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TbfPrismMark extends StatelessWidget {
  final double size;
  const _TbfPrismMark({required this.size});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.28),
      child: Image.asset(
        'assets/images/favicon-192x192.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
      ),
    );
  }
}

class _WhatsNewItem {
  final String assetPath;
  final String tag;
  final String title;
  final String summary;

  const _WhatsNewItem({
    required this.assetPath,
    required this.tag,
    required this.title,
    required this.summary,
  });
}
