class TbfRegion {
  final String id;
  final String name;
  final int totalBooths;
  final int bookedBooths;
  final List<String> bookedCodes;

  const TbfRegion({
    required this.id,
    required this.name,
    required this.totalBooths,
    required this.bookedBooths,
    required this.bookedCodes,
  });

  factory TbfRegion.fromJson(Map<String, dynamic> json) {
    final codes = (json['bookedCodes'] as List<dynamic>? ?? [])
        .map((e) => e.toString().trim().toUpperCase())
        .where((e) => e.isNotEmpty)
        .toList();
    return TbfRegion(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      totalBooths: (json['totalBooths'] as num?)?.toInt() ?? 140,
      bookedBooths: (json['bookedBooths'] as num?)?.toInt() ?? codes.length,
      bookedCodes: codes,
    );
  }
}

class TbfBoothPackage {
  final String id;
  final String zonePrefix;
  final String nameSw;
  final String nameEn;
  final String nameZh;
  final String sizeSw;
  final String sizeEn;
  final String sizeZh;
  final int price;
  final int badgeCount;

  const TbfBoothPackage({
    required this.id,
    required this.zonePrefix,
    required this.nameSw,
    required this.nameEn,
    required this.nameZh,
    required this.sizeSw,
    required this.sizeEn,
    required this.sizeZh,
    required this.price,
    required this.badgeCount,
  });

  String localizedName(String lang) {
    if (lang == 'zh' && nameZh.isNotEmpty) return nameZh;
    if (lang == 'sw' && nameSw.isNotEmpty) return nameSw;
    return nameEn.isNotEmpty ? nameEn : nameSw;
  }

  String localizedSize(String lang) {
    if (lang == 'zh' && sizeZh.isNotEmpty) return sizeZh;
    if (lang == 'sw' && sizeSw.isNotEmpty) return sizeSw;
    return sizeEn.isNotEmpty ? sizeEn : sizeSw;
  }

  factory TbfBoothPackage.fromJson(Map<String, dynamic> json) {
    return TbfBoothPackage(
      id: (json['id'] ?? '').toString(),
      zonePrefix: (json['zonePrefix'] ?? 'B').toString().toUpperCase(),
      nameSw: (json['nameSw'] ?? json['name'] ?? '').toString(),
      nameEn: (json['nameEn'] ?? json['name'] ?? '').toString(),
      nameZh: (json['nameZh'] ?? '').toString(),
      sizeSw: (json['sizeSw'] ?? '').toString(),
      sizeEn: (json['sizeEn'] ?? '').toString(),
      sizeZh: (json['sizeZh'] ?? '').toString(),
      price: (json['price'] as num?)?.toInt() ?? 350000,
      badgeCount: (json['badgeCount'] as num?)?.toInt() ?? 2,
    );
  }
}

class TbfAnnouncement {
  final String id;
  final String type;
  final String categorySw;
  final String categoryEn;
  final String categoryZh;
  final String regionSw;
  final String regionEn;
  final String regionZh;
  final String titleSw;
  final String titleEn;
  final String titleZh;
  final String summarySw;
  final String summaryEn;
  final String summaryZh;

  const TbfAnnouncement({
    required this.id,
    required this.type,
    required this.categorySw,
    required this.categoryEn,
    required this.categoryZh,
    required this.regionSw,
    required this.regionEn,
    required this.regionZh,
    required this.titleSw,
    required this.titleEn,
    required this.titleZh,
    required this.summarySw,
    required this.summaryEn,
    required this.summaryZh,
  });

  String localizedTitle(String lang) {
    if (lang == 'zh' && titleZh.isNotEmpty) return titleZh;
    if (lang == 'sw' && titleSw.isNotEmpty) return titleSw;
    return titleEn.isNotEmpty ? titleEn : titleSw;
  }

  String localizedSummary(String lang) {
    if (lang == 'zh' && summaryZh.isNotEmpty) return summaryZh;
    if (lang == 'sw' && summarySw.isNotEmpty) return summarySw;
    return summaryEn.isNotEmpty ? summaryEn : summarySw;
  }

  String localizedCategory(String lang) {
    if (lang == 'zh' && categoryZh.isNotEmpty) return categoryZh;
    if (lang == 'sw' && categorySw.isNotEmpty) return categorySw;
    return categoryEn.isNotEmpty ? categoryEn : categorySw;
  }

  factory TbfAnnouncement.fromJson(Map<String, dynamic> json) {
    return TbfAnnouncement(
      id: (json['id'] ?? '').toString(),
      type: (json['type'] ?? 'EVENT').toString(),
      categorySw: (json['categorySw'] ?? json['category'] ?? '').toString(),
      categoryEn: (json['categoryEn'] ?? json['category'] ?? '').toString(),
      categoryZh: (json['categoryZh'] ?? '').toString(),
      regionSw: (json['regionSw'] ?? json['region'] ?? '').toString(),
      regionEn: (json['regionEn'] ?? json['region'] ?? '').toString(),
      regionZh: (json['regionZh'] ?? '').toString(),
      titleSw: (json['titleSw'] ?? json['title'] ?? '').toString(),
      titleEn: (json['titleEn'] ?? json['title'] ?? '').toString(),
      titleZh: (json['titleZh'] ?? '').toString(),
      summarySw: (json['summarySw'] ?? json['summary'] ?? '').toString(),
      summaryEn: (json['summaryEn'] ?? json['summary'] ?? '').toString(),
      summaryZh: (json['summaryZh'] ?? '').toString(),
    );
  }
}

class TbfDestination {
  final String regionId;
  final String regionNameSw;
  final String regionNameEn;
  final String regionNameZh;
  final String venueSw;
  final String venueEn;
  final String venueZh;
  final String eventDatesSw;
  final String eventDatesEn;
  final String eventDatesZh;

  const TbfDestination({
    required this.regionId,
    required this.regionNameSw,
    required this.regionNameEn,
    required this.regionNameZh,
    required this.venueSw,
    required this.venueEn,
    required this.venueZh,
    required this.eventDatesSw,
    required this.eventDatesEn,
    required this.eventDatesZh,
  });

  String localizedRegion(String lang) {
    if (lang == 'zh' && regionNameZh.isNotEmpty) return regionNameZh;
    if (lang == 'sw' && regionNameSw.isNotEmpty) return regionNameSw;
    return regionNameEn;
  }

  String localizedVenue(String lang) {
    if (lang == 'zh' && venueZh.isNotEmpty) return venueZh;
    if (lang == 'sw' && venueSw.isNotEmpty) return venueSw;
    return venueEn;
  }

  String localizedDates(String lang) {
    if (lang == 'zh' && eventDatesZh.isNotEmpty) return eventDatesZh;
    if (lang == 'sw' && eventDatesSw.isNotEmpty) return eventDatesSw;
    return eventDatesEn;
  }

  factory TbfDestination.fromJson(Map<String, dynamic> json) {
    return TbfDestination(
      regionId: (json['regionId'] ?? 'tba').toString(),
      regionNameSw: (json['regionNameSw'] ?? json['regionName'] ?? 'Mkoa Utatangazwa').toString(),
      regionNameEn: (json['regionNameEn'] ?? json['regionName'] ?? 'Host Region TBA').toString(),
      regionNameZh: (json['regionNameZh'] ?? '').toString(),
      venueSw: (json['venueSw'] ?? json['venue'] ?? 'Viwanja Rasmi').toString(),
      venueEn: (json['venueEn'] ?? json['venue'] ?? 'Official Fairgrounds').toString(),
      venueZh: (json['venueZh'] ?? '').toString(),
      eventDatesSw: (json['eventDatesSw'] ?? json['eventDates'] ?? 'Tarehe Zitatangazwa').toString(),
      eventDatesEn: (json['eventDatesEn'] ?? json['eventDates'] ?? 'Dates To Be Announced').toString(),
      eventDatesZh: (json['eventDatesZh'] ?? '').toString(),
    );
  }
}

class TbfBooking {
  final String id;
  final String? batchId;
  final String? selcomOrderId;
  final String businessName;
  final String tagline;
  final String contactPerson;
  final String phone;
  final String email;
  final String sector;
  final String packageId;
  final String packageName;
  final String boothCode;
  final List<String> cities;
  final int totalAmount;
  final String paymentMethod;
  final String status;
  final String? lastPaymentOutcome;
  final String? lastGatewayMessage;
  final String? selcomGatewayUrl;
  final String? selcomReference;
  final String? paymentExpiresAt;
  final String? createdAt;
  final String? paidAt;
  final String? manageToken;
  final bool unmasked;
  final String? localPin;

  const TbfBooking({
    required this.id,
    this.batchId,
    this.selcomOrderId,
    required this.businessName,
    required this.tagline,
    required this.contactPerson,
    required this.phone,
    required this.email,
    required this.sector,
    required this.packageId,
    required this.packageName,
    required this.boothCode,
    required this.cities,
    required this.totalAmount,
    required this.paymentMethod,
    required this.status,
    this.lastPaymentOutcome,
    this.lastGatewayMessage,
    this.selcomGatewayUrl,
    this.selcomReference,
    this.paymentExpiresAt,
    this.createdAt,
    this.paidAt,
    this.manageToken,
    this.unmasked = false,
    this.localPin,
  });

  bool get isPaid {
    final s = status.toLowerCase().trim();
    return s == 'paid' || s == 'confirmed';
  }

  bool get isPaymentFailed {
    if (isPaid) return false;
    final out = (lastPaymentOutcome ?? '').toUpperCase().trim();
    if (out == 'INSUFFICIENT_FUNDS' || out == 'CANCELLED' || out == 'FAILED') {
      return true;
    }
    return isCancelledOrExpired;
  }

  bool get isAwaitingPayment => !isPaid && !isPaymentFailed && status.toLowerCase().trim() == 'awaiting payment';

  bool get isCancelledOrExpired {
    final s = status.toLowerCase().trim();
    return s == 'cancelled' || s == 'expired';
  }

  String get qrPayload => 'https://biasharafestival.co.tz/#verify?ref=$id&booth=$boothCode';

  TbfBooking copyWith({String? localPin, String? manageToken, String? status}) {
    return TbfBooking(
      id: id,
      batchId: batchId,
      selcomOrderId: selcomOrderId,
      businessName: businessName,
      tagline: tagline,
      contactPerson: contactPerson,
      phone: phone,
      email: email,
      sector: sector,
      packageId: packageId,
      packageName: packageName,
      boothCode: boothCode,
      cities: cities,
      totalAmount: totalAmount,
      paymentMethod: paymentMethod,
      status: status ?? this.status,
      lastPaymentOutcome: lastPaymentOutcome,
      lastGatewayMessage: lastGatewayMessage,
      selcomGatewayUrl: selcomGatewayUrl,
      selcomReference: selcomReference,
      paymentExpiresAt: paymentExpiresAt,
      createdAt: createdAt,
      paidAt: paidAt,
      manageToken: manageToken ?? this.manageToken,
      unmasked: unmasked,
      localPin: localPin ?? this.localPin,
    );
  }

  factory TbfBooking.fromJson(Map<String, dynamic> json, {String? localPin}) {
    return TbfBooking(
      id: (json['id'] ?? '').toString(),
      batchId: json['batchId']?.toString(),
      selcomOrderId: json['selcomOrderId']?.toString(),
      businessName: (json['businessName'] ?? '').toString(),
      tagline: (json['tagline'] ?? '').toString(),
      contactPerson: (json['contactPerson'] ?? '-').toString(),
      phone: (json['phone'] ?? '-').toString(),
      email: (json['email'] ?? '-').toString(),
      sector: (json['sector'] ?? 'Biashara & Huduma').toString(),
      packageId: (json['packageId'] ?? 'standard-booth').toString(),
      packageName: (json['packageName'] ?? 'Standard SME Booth (3m x 3m)').toString(),
      boothCode: (json['boothCode'] ?? '').toString().toUpperCase(),
      cities: (json['cities'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
      totalAmount: (json['totalAmount'] as num?)?.toInt() ?? 0,
      paymentMethod: (json['paymentMethod'] ?? 'M-Pesa / Mixx by Yas / Airtel Money').toString(),
      status: (json['status'] ?? 'Awaiting Payment').toString(),
      lastPaymentOutcome: json['lastPaymentOutcome']?.toString(),
      lastGatewayMessage: json['lastGatewayMessage']?.toString(),
      selcomGatewayUrl: json['selcomGatewayUrl']?.toString(),
      selcomReference: json['selcomReference']?.toString(),
      paymentExpiresAt: json['paymentExpiresAt']?.toString(),
      createdAt: json['createdAt']?.toString(),
      paidAt: json['paidAt']?.toString(),
      manageToken: json['manageToken']?.toString(),
      unmasked: json['unmasked'] == true,
      localPin: localPin,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'batchId': batchId,
        'selcomOrderId': selcomOrderId,
        'businessName': businessName,
        'tagline': tagline,
        'contactPerson': contactPerson,
        'phone': phone,
        'email': email,
        'sector': sector,
        'packageId': packageId,
        'packageName': packageName,
        'boothCode': boothCode,
        'cities': cities,
        'totalAmount': totalAmount,
        'paymentMethod': paymentMethod,
        'status': status,
        'lastPaymentOutcome': lastPaymentOutcome,
        'lastGatewayMessage': lastGatewayMessage,
        'selcomGatewayUrl': selcomGatewayUrl,
        'selcomReference': selcomReference,
        'paymentExpiresAt': paymentExpiresAt,
        'createdAt': createdAt,
        'paidAt': paidAt,
        'manageToken': manageToken,
        'unmasked': unmasked,
      };
}

class TbfExhibitorProfile {
  final String contactPerson;
  final String phone;
  final String email;
  final String businessName;
  final String sector;
  final String tagline;

  const TbfExhibitorProfile({
    this.contactPerson = '',
    this.phone = '',
    this.email = '',
    this.businessName = '',
    this.sector = 'Biashara & Huduma',
    this.tagline = '',
  });

  bool get isPopulated => contactPerson.isNotEmpty && (phone.isNotEmpty || email.isNotEmpty);

  Map<String, dynamic> toJson() => {
        'contactPerson': contactPerson,
        'phone': phone,
        'email': email,
        'businessName': businessName,
        'sector': sector,
        'tagline': tagline,
      };

  factory TbfExhibitorProfile.fromJson(Map<String, dynamic> json) => TbfExhibitorProfile(
        contactPerson: (json['contactPerson'] ?? '').toString(),
        phone: (json['phone'] ?? '').toString(),
        email: (json['email'] ?? '').toString(),
        businessName: (json['businessName'] ?? '').toString(),
        sector: (json['sector'] ?? 'Biashara & Huduma').toString(),
        tagline: (json['tagline'] ?? '').toString(),
      );
}

class TbfCartItem {
  final String boothCode;
  final String packageId;
  final String packageName;
  final int unitPrice;
  final String businessName;
  final String sector;
  final String tagline;

  const TbfCartItem({
    required this.boothCode,
    required this.packageId,
    required this.packageName,
    required this.unitPrice,
    required this.businessName,
    required this.sector,
    required this.tagline,
  });

  TbfCartItem copyWith({
    String? businessName,
    String? sector,
    String? tagline,
  }) {
    return TbfCartItem(
      boothCode: boothCode,
      packageId: packageId,
      packageName: packageName,
      unitPrice: unitPrice,
      businessName: businessName ?? this.businessName,
      sector: sector ?? this.sector,
      tagline: tagline ?? this.tagline,
    );
  }
}

class FloorplanZoneSpec {
  final String prefix;
  final int count;
  final int defaultPrice;
  final String defaultPackageId;
  final String titleSw;
  final String titleEn;
  final String titleZh;

  const FloorplanZoneSpec({
    required this.prefix,
    required this.count,
    required this.defaultPrice,
    required this.defaultPackageId,
    required this.titleSw,
    required this.titleEn,
    required this.titleZh,
  });

  List<String> get codes => List<String>.generate(
        count,
        (i) => '$prefix-${(i + 1).toString().padLeft(2, '0')}',
      );
}

const List<FloorplanZoneSpec> kTbfZones = [
  FloorplanZoneSpec(
    prefix: 'B',
    count: 60,
    defaultPrice: 350000,
    defaultPackageId: 'standard-booth',
    titleSw: 'Zone B — Ukumbi Mkuu wa SME (3m x 3m)',
    titleEn: 'Zone B — Main SME Hall (3m x 3m)',
    titleZh: 'B区 — 主中小企业展馆',
  ),
  FloorplanZoneSpec(
    prefix: 'SME',
    count: 48,
    defaultPrice: 150000,
    defaultPackageId: 'sme-desk',
    titleSw: 'Zone SME — Kijana & Startup Desk',
    titleEn: 'Zone SME — Youth & Startup Desk',
    titleZh: 'SME区 — 青年创业专席',
  ),
  FloorplanZoneSpec(
    prefix: 'A',
    count: 24,
    defaultPrice: 750000,
    defaultPackageId: 'executive-pavilion',
    titleSw: 'Zone A — Prime Executive Boulevard',
    titleEn: 'Zone A — Prime Executive Boulevard',
    titleZh: 'A区 — 尊享行政大道',
  ),
  FloorplanZoneSpec(
    prefix: 'FOOD',
    count: 28,
    defaultPrice: 400000,
    defaultPackageId: 'food-court',
    titleSw: 'Zone FOOD — Chakula, Kahawa & Lifestyle',
    titleEn: 'Zone FOOD — Food Court & Coffee Arena',
    titleZh: '美食区 — 餐饮咖啡广场',
  ),
];

const List<String> kTbfSectors = [
  'Agribusiness & Food Processing',
  'FMCG & Wholesale Trade',
  'Manufacturing & Hardware',
  'Cosmetics, Fashion & Crafts',
  'FinTech, Banking & Telecom',
  'Clean Energy & Solar Tech',
  'Real Estate & Construction',
  'Biashara & Huduma',
];
