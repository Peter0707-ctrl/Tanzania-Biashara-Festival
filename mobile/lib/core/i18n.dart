class TbfStrings {
  final String lang;
  const TbfStrings(this.lang);

  bool get isSw => lang == 'sw';
  bool get isZh => lang == 'zh';

  String tr(String sw, String en, [String? zh]) {
    if (isZh && zh != null && zh.isNotEmpty) return zh;
    if (isSw) return sw;
    return en;
  }

  String get appTitle => 'Biashara Festival';
  String get fullBrand => 'Tanzania Biashara Festival';
  String get navHome => tr('Nyumbani', 'Home', '首页');
  String get navTicket => tr('Tiketi', 'Ticket', '通行证');
  String get navAccount => tr('Akaunti', 'Account', '账户');

  String get reserveTitle => tr(
        'Hifadhi Banda Lako la Maonyesho',
        'Reserve Your Exhibition Booth',
        '预订您的专属展位',
      );
  String get reserveSubtitle => tr(
        'Onyesha bidhaa zako Tanzania nzima. Chagua banda moja au mabanda mengi kwa biashara zako.',
        'Showcase your brand across Tanzania. Book one booth or multiple booths for all your businesses.',
        '在坦桑尼亚全国巡展中展示您的品牌与商品，支持多企业与多展位预订。',
      );
  String get bookBoothCta => tr('+ Hifadhi Banda', '+ Book Booth', '+ 预订展位');
  String get findWithPin => tr('Tafuta kwa PIN', 'Find with PIN', 'PIN码查询');
  String get featuredBusinesses => tr(
        'Biashara Zinazoonyesha',
        'Featured Businesses',
        '优选参展企业',
      );
  String get becomePartnerTitle => tr('Kuwa Mshirika / Mdhamini', 'Become a Partner', '成为赞助合作伙伴');
  String get becomePartnerDesc => tr(
        'Tangaza taasisi, benki au kampuni yako mbele ya wafanyabiashara & wawekezaji.',
        'Promote your institution, bank or brand to entrepreneurs and regional investors.',
        '面向全国企业家与投资者推广您的银行、机构或品牌。',
      );
  String get applyNow => tr('Omba', 'Apply', '立即申请');
  String get officialUpdates => tr(
        'Matukio & Taarifa Rasmi',
        'Official Events & Updates',
        '官方动态与公告',
      );

  String get chooseBoothsHeading => tr(
        'Chagua Banda / Mabanda (Hadi 5)',
        'Select Booths to Book (Up to 5)',
        '选择展位（单次最多5个）',
      );
  String get noTicketSubtitle => tr(
        'Hujabook banda bado kwenye simu hii. Gusa banda lililo wazi hapa chini uanze, au tafuta tiketi yako kwa PIN.',
        'No active pass saved on this phone yet. Tap any open booth below to reserve, or find an existing pass with your PIN.',
        '当前设备暂无已保存的通行证。请点击下方空闲展位预订，或使用PIN码找回通行证。',
      );
  String get exhibitorAccountAllBooths => tr(
        'Akaunti ya Mshiriki • Mabanda Yote',
        'Exhibitor Account • All Booths',
        '参展商账户 • 全部展位',
      );
  String get addAnotherBooth => tr(
        '+ Book Banda Lingine / Biashara Nyingine',
        '+ Book Another Booth / Business',
        '+ 预订更多展位 / 添加企业',
      );
  String get savePassPng => tr(
        'Pakua / Hifadhi Pass (PNG)',
        'Download / Save Pass (PNG)',
        '保存电子通行证 (PNG)',
      );
}
