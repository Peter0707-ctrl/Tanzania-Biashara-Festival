import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../core/theme.dart';
import '../models/tbf_models.dart';
import '../state/tbf_store.dart';

Future<void> showMultiBoothCheckoutSheet(
  BuildContext context,
  TbfStore store, {
  String? prefillBoothCode,
  String? initialZone,
}) async {
  if (initialZone != null) {
    store.setSelectedZone(initialZone);
  }
  if (prefillBoothCode != null && !store.cart.any((e) => e.boothCode == prefillBoothCode)) {
    store.toggleCartBooth(prefillBoothCode);
  }
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _MultiBoothWizardSheet(store: store, initialZone: initialZone),
  );
}

/// 3-Step Guided Wizard instead of a long single scrolling form:
/// Step 0: City & Stage Floorplan Slot Picker
/// Step 1: Business & Sector per Booth (Multi-Business supported)
/// Step 2: Express Selcom Contact & Confirm
class _MultiBoothWizardSheet extends StatefulWidget {
  final TbfStore store;
  final String? initialZone;
  const _MultiBoothWizardSheet({required this.store, this.initialZone});

  @override
  State<_MultiBoothWizardSheet> createState() => _MultiBoothWizardSheetState();
}

class _MultiBoothWizardSheetState extends State<_MultiBoothWizardSheet> {
  int _step = 0;
  final _contactCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final Map<String, TextEditingController> _bizNameCtrls = {};
  final Set<String> _selectedCities = {};
  bool _submitting = false;
  String? _error;
  late String _selectedZone;

  @override
  void initState() {
    super.initState();
    final p = widget.store.profile;
    _contactCtrl.text = p.contactPerson;
    _phoneCtrl.text = p.phone;
    _emailCtrl.text = p.email;
    _selectedZone = widget.initialZone ?? widget.store.selectedZonePrefix;
    _selectedCities.add(widget.store.selectedCity);
    _syncItemControllers();
  }

  void _syncItemControllers() {
    final cartCodes = widget.store.cart.map((e) => e.boothCode).toSet();
    final staleKeys = _bizNameCtrls.keys.where((k) => !cartCodes.contains(k)).toList();
    for (final k in staleKeys) {
      _bizNameCtrls.remove(k)?.dispose();
    }
    for (final item in widget.store.cart) {
      _bizNameCtrls.putIfAbsent(
        item.boothCode,
        () => TextEditingController(
          text: item.businessName.isNotEmpty
              ? item.businessName
              : widget.store.profile.businessName,
        ),
      );
    }
  }

  @override
  void dispose() {
    _contactCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    for (final c in _bizNameCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _detectCarrier(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    final tail = digits.length >= 9 ? digits.substring(digits.length - 9) : digits;
    if (tail.startsWith('74') || tail.startsWith('75') || tail.startsWith('76')) return 'Vodacom M-Pesa';
    if (tail.startsWith('71') || tail.startsWith('65') || tail.startsWith('67')) return 'Mixx by Yas';
    if (tail.startsWith('78') || tail.startsWith('68') || tail.startsWith('69')) return 'Airtel Money';
    if (tail.startsWith('62')) return 'HaloPesa';
    return 'M-Pesa / Mixx / Airtel';
  }

  int _computeTotal() {
    final cityCount = _selectedCities.isEmpty ? 1 : _selectedCities.length;
    var sum = 0;
    final cartCodes = widget.store.cart.map((e) => e.boothCode).toSet();
    final staleKeys = _bizNameCtrls.keys.where((k) => !cartCodes.contains(k)).toList();
    for (final k in staleKeys) {
      _bizNameCtrls.remove(k)?.dispose();
    }
    for (final item in widget.store.cart) {
      final sub = item.unitPrice * cityCount;
      final disc = cityCount >= 2 ? (sub * 0.15).round() : 0;
      sum += (sub - disc);
    }
    return sum;
  }

  void _nextStep() {
    final s = widget.store.str;
    if (_step == 0) {
      if (widget.store.cart.isEmpty) {
        setState(() => _error = s.tr(
              'Gusa angalau banda 1 kwenye ramani kuendelea.',
              'Tap at least 1 open booth slot on the floorplan.',
              '请至少选择1个展位。',
            ));
        return;
      }
      setState(() {
        _error = null;
        _step = 1;
      });
      return;
    }
    if (_step == 1) {
      for (final it in widget.store.cart) {
        if ((_bizNameCtrls[it.boothCode]?.text ?? '').trim().isEmpty) {
          setState(() => _error = s.tr(
                'Weka jina la biashara kwa banda ${it.boothCode}.',
                'Enter a business name for booth ${it.boothCode}.',
                '请为展位 ${it.boothCode} 填写企业名称。',
              ));
          return;
        }
      }
      setState(() {
        _error = null;
        _step = 2;
      });
    }
  }

  Future<void> _submit() async {
    final s = widget.store.str;
    final cart = widget.store.cart;
    final contact = _contactCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    if (contact.isEmpty || !TbfStore.isValidPhoneInput(phone) || !email.contains('@') || !email.contains('.')) {
      setState(() => _error = s.tr(
            'Jaza jina, email sahihi, na namba kamili ya simu (mfano +255712345678 au 0712345678).',
            'Enter contact name, valid email, and full phone number (e.g. +255712345678 or 0712345678).',
            '请填写联系人、有效邮箱以及完整手机号（例如 +255712345678 或 0712345678）。',
          ));
      return;
    }

    final prepared = cart
        .map((it) => it.copyWith(businessName: (_bizNameCtrls[it.boothCode]?.text ?? '').trim()))
        .toList();

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final res = await widget.store.submitBookingsCheckout(
        items: prepared,
        contactPerson: contact,
        phone: phone,
        email: email,
        cities: _selectedCities.toList(),
        paymentMethod: _detectCarrier(phone),
        clientRequestId: const Uuid().v4(),
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.store.setTab(1);
      final pin = res['accessPin']?.toString() ?? '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 6),
          backgroundColor: TbfColors.primary,
          content: Text(
            s.tr(
              'Mabanda ${prepared.length} yamehifadhiwa! PIN: $pin. Angalia USSD push.',
              'Reserved ${prepared.length} booth(s)! PIN: $pin. Approve the Selcom prompt on your phone.',
              '已成功预订 ${prepared.length} 个展位！PIN：$pin，请在手机上确认付款。',
            ),
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store.str;
    final fmt = NumberFormat('#,###');
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.65,
      maxChildSize: 0.96,
      builder: (_, scrollCtrl) {
        return AnimatedBuilder(
          animation: widget.store,
          builder: (context, _) {
            _syncItemControllers();
            final cart = widget.store.cart;
            final zoneSpec = kTbfZones.firstWhere(
              (z) => z.prefix == _selectedZone,
              orElse: () => kTbfZones.first,
            );
            final taken = widget.store.bookedOrHeldCodesForCity(
              _selectedCities.isNotEmpty ? _selectedCities.first : widget.store.selectedCity,
            );
            final total = _computeTotal();
            final carrier = _detectCarrier(_phoneCtrl.text);

            return Container(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 18 + bottomInset + bottomSafe),
              decoration: const BoxDecoration(
                color: TbfColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          switch (_step) {
                            0 => s.tr('1. Chagua Mkoa & Mabanda', '1. Pick City & Booth Slots', '1. 选择城市与展位'),
                            1 => s.tr('2. Biashara Kwenye Mabanda', '2. Assign Businesses', '2. 填写参展企业'),
                            _ => s.tr('3. Lipa kwa Selcom', '3. Express Selcom Pay', '3. Selcom 确认支付'),
                          },
                          style: TbfTheme.headingStyle(size: 20),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: TbfColors.mintTint,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${cart.length}/5',
                          style: TbfTheme.bodyStyle(
                            size: 12,
                            weight: FontWeight.w800,
                            color: TbfColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Step Indicator Dots
                  Row(
                    children: List.generate(3, (idx) {
                      final active = idx <= _step;
                      return Expanded(
                        child: Container(
                          height: 4,
                          margin: EdgeInsets.only(right: idx < 2 ? 6 : 0),
                          decoration: BoxDecoration(
                            color: active ? TbfColors.primary : TbfColors.background,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 14),

                  Expanded(
                    child: ListView(
                      controller: scrollCtrl,
                      children: [
                        if (_error != null) ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: TbfColors.dangerBg,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              _error!,
                              style: TbfTheme.bodyStyle(size: 12.5, color: TbfColors.danger),
                            ),
                          ),
                        ],

                        if (_step == 0) ...[
                          Text(
                            s.tr('Mkoa / Mikoa (2+ = Punguzo 15%)', 'Cities (2+ = 15% Off)', '城市（2+城市享85折）'),
                            style: TbfTheme.bodyStyle(size: 12.5, weight: FontWeight.w700, color: TbfColors.muted),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: widget.store.regions.map((r) {
                              final active = _selectedCities.contains(r.name);
                              return ChoiceChip(
                                selected: active,
                                selectedColor: TbfColors.primary,
                                backgroundColor: TbfColors.background,
                                side: BorderSide.none,
                                label: Text(
                                  r.name,
                                  style: TbfTheme.bodyStyle(
                                    size: 12,
                                    weight: FontWeight.w700,
                                    color: active ? Colors.white : TbfColors.ink,
                                  ),
                                ),
                                onSelected: (v) {
                                  setState(() {
                                    if (v) {
                                      _selectedCities.add(r.name);
                                    } else if (_selectedCities.length > 1) {
                                      _selectedCities.remove(r.name);
                                    }
                                  });
                                },
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 16),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: kTbfZones.map((z) {
                                final sel = z.prefix == _selectedZone;
                                final pkg = widget.store.packageForPrefix(z.prefix);
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    selected: sel,
                                    selectedColor: TbfColors.primary,
                                    backgroundColor: TbfColors.background,
                                    side: BorderSide.none,
                                    label: Text(
                                      'Zone ${z.prefix} • ${pkg.price ~/ 1000}k',
                                      style: TbfTheme.bodyStyle(
                                        size: 12,
                                        weight: FontWeight.w700,
                                        color: sel ? Colors.white : TbfColors.ink,
                                      ),
                                    ),
                                    onSelected: (_) => setState(() => _selectedZone = z.prefix),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: TbfColors.background,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '★ ${s.tr("JUKWAA KUU & NJIA KUU YA MAONYESHO", "MAIN EXHIBITION AISLE & STAGE", "主舞台及中心通道")} ★',
                              style: TbfTheme.bodyStyle(
                                size: 10.5,
                                weight: FontWeight.w800,
                                color: TbfColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 4,
                              mainAxisSpacing: 8,
                              crossAxisSpacing: 8,
                              childAspectRatio: 1.75,
                            ),
                            itemCount: zoneSpec.codes.length,
                            itemBuilder: (_, idx) {
                              final code = zoneSpec.codes[idx];
                              final isTaken = taken.contains(code);
                              final inCart = cart.any((e) => e.boothCode == code);
                              return InkWell(
                                onTap: isTaken ? null : () => widget.store.toggleCartBooth(code),
                                borderRadius: BorderRadius.circular(12),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 140),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: inCart
                                        ? TbfColors.primary
                                        : isTaken
                                            ? const Color(0xFFE7EBEA)
                                            : TbfColors.mintTint,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    code,
                                    style: TbfTheme.bodyStyle(
                                      size: 12,
                                      weight: FontWeight.w700,
                                      color: inCart
                                          ? Colors.white
                                          : isTaken
                                              ? TbfColors.muted
                                              : TbfColors.primaryDark,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ] else if (_step == 1) ...[
                          Text(
                            s.tr(
                              'Unaweza kuweka biashara tofauti kwa kila banda (Multi-Business).',
                              'Assign your business & sector for each reserved booth.',
                              '可为每个展位填写不同的参展企业名称与行业。',
                            ),
                            style: TbfTheme.bodyStyle(size: 13, color: TbfColors.muted),
                          ),
                          const SizedBox(height: 12),
                          ...List.generate(cart.length, (i) {
                            final item = cart[i];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: TbfColors.background,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: TbfColors.primary,
                                          borderRadius: BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          '#${item.boothCode}',
                                          style: TbfTheme.bodyStyle(size: 12, weight: FontWeight.w700, color: Colors.white),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'TZS ${fmt.format(item.unitPrice)}',
                                          style: TbfTheme.bodyStyle(size: 12.5, weight: FontWeight.w700),
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.close_rounded, size: 18),
                                        onPressed: () => widget.store.removeCartItem(item.boothCode),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  TextField(
                                    controller: _bizNameCtrls[item.boothCode],
                                    decoration: InputDecoration(
                                      fillColor: TbfColors.surface,
                                      labelText: s.tr('Jina la Biashara #${i + 1}', 'Business Name #${i + 1}', '企业名称 #${i + 1}'),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  DropdownButtonFormField<String>(
                                    initialValue: kTbfSectors.contains(item.sector) ? item.sector : kTbfSectors.first,
                                    items: kTbfSectors
                                        .map((sec) => DropdownMenuItem(
                                              value: sec,
                                              child: Text(sec, overflow: TextOverflow.ellipsis),
                                            ))
                                        .toList(),
                                    onChanged: (v) {
                                      if (v != null) widget.store.updateCartItem(i, sector: v);
                                    },
                                    decoration: InputDecoration(
                                      fillColor: TbfColors.surface,
                                      labelText: s.tr('Sekta', 'Sector', '行业'),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ] else ...[
                          TextField(
                            controller: _contactCtrl,
                            decoration: InputDecoration(
                              labelText: s.tr('Jina la Mhusika', 'Contact Person', '联系人'),
                              prefixIcon: const Icon(Icons.person_outline_rounded, size: 19),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _phoneCtrl,
                            keyboardType: TextInputType.phone,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: s.tr('Namba ya Malipo', 'Mobile Money Number', '移动支付手机号'),
                              prefixIcon: const Icon(Icons.phone_outlined, size: 19),
                              suffixIcon: Padding(
                                padding: const EdgeInsets.only(right: 10),
                                child: Chip(
                                  visualDensity: VisualDensity.compact,
                                  backgroundColor: TbfColors.mintTint,
                                  side: BorderSide.none,
                                  label: Text(
                                    carrier,
                                    style: TbfTheme.bodyStyle(
                                      size: 11,
                                      weight: FontWeight.w700,
                                      color: TbfColors.primary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Email Address',
                              prefixIcon: Icon(Icons.email_outlined, size: 19),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: TbfColors.background,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              children: cart
                                  .map((e) => Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 4),
                                        child: Row(
                                          children: [
                                            Text('#${e.boothCode}', style: TbfTheme.bodyStyle(size: 12.5, weight: FontWeight.w700, color: TbfColors.primary)),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                (_bizNameCtrls[e.boothCode]?.text ?? '').trim(),
                                                style: TbfTheme.bodyStyle(size: 12.5),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            Text('TZS ${fmt.format(e.unitPrice)}', style: TbfTheme.bodyStyle(size: 12.5, weight: FontWeight.w700)),
                                          ],
                                        ),
                                      ))
                                  .toList(),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Bottom Express Action Strip
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: TbfColors.mintTint,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        if (_step > 0) ...[
                          IconButton(
                            onPressed: () => setState(() {
                              _step--;
                              _error = null;
                            }),
                            icon: const Icon(Icons.arrow_back_rounded, color: TbfColors.primary),
                          ),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${cart.length} ${s.tr("Banda", "Booth(s)", "展位")} • ${_selectedCities.length} ${s.tr("Mkoa", "City", "城市")}',
                                style: TbfTheme.bodyStyle(size: 11.5, color: TbfColors.primaryDark),
                              ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'TZS ${fmt.format(total)}',
                                  maxLines: 1,
                                  style: TbfTheme.headingStyle(size: 18, color: TbfColors.primary),
                                ),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          onPressed: _submitting ? null : (_step < 2 ? _nextStep : _submit),
                          style: ElevatedButton.styleFrom(shape: const StadiumBorder()),
                          child: _submitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : Text(
                                  _step < 2
                                      ? s.tr('Endelea  →', 'Next  →', '下一步  →')
                                      : s.tr('Lipa Sasa', 'Reserve & Pay', '立即支付'),
                                ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
