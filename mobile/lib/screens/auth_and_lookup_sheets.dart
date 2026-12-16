import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/tbf_models.dart';
import '../state/tbf_store.dart';

/// Single-purpose sheet to import an existing website booking using Email/Phone + 6-Digit PIN.
Future<void> showPinImportSheet(BuildContext context, TbfStore store) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _PinImportSheet(store: store),
  );
}

/// Single-purpose sheet to update saved Company Profile for 1-Tap checkout.
Future<void> showCompanyProfileSheet(BuildContext context, TbfStore store) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _CompanyProfileSheet(store: store),
  );
}

class _PinImportSheet extends StatefulWidget {
  final TbfStore store;
  const _PinImportSheet({required this.store});

  @override
  State<_PinImportSheet> createState() => _PinImportSheetState();
}

class _PinImportSheetState extends State<_PinImportSheet> {
  final _contactCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final p = widget.store.profile;
    if (p.email.isNotEmpty) {
      _contactCtrl.text = p.email;
    } else if (p.phone.isNotEmpty) {
      _contactCtrl.text = p.phone;
    }
  }

  @override
  void dispose() {
    _contactCtrl.dispose();
    _pinCtrl.dispose();
    _refCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final s = widget.store.str;
    final contact = _contactCtrl.text.trim();
    final pin = _pinCtrl.text.trim();
    final ref = _refCtrl.text.trim().toUpperCase();
    if (contact.isEmpty || (pin.length < 4 && ref.isEmpty)) {
      setState(() => _error = s.tr(
            'Weka Email/Simu na 6-Digit PIN (au Booking Ref).',
            'Enter Email/Phone and your 6-digit PIN (or Booking Ref).',
            '请输入邮箱/手机号及6位PIN码或预订编号。',
          ));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (ref.isNotEmpty) {
        await widget.store.lookupByRef(ref: ref, emailOrPhone: contact, pin: pin);
      } else {
        await widget.store.signInWithPin(emailOrPhone: contact, pin: pin);
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.store.setTab(1);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: TbfColors.primary,
          content: Text(
            s.tr(
              'Mabanda ${widget.store.myBookings.length} yameongezwa!',
              '${widget.store.myBookings.length} booth pass(es) loaded!',
              '已成功导入 ${widget.store.myBookings.length} 个展位通行证！',
            ),
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store.str;
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        28 + MediaQuery.viewInsetsOf(context).bottom + MediaQuery.paddingOf(context).bottom,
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
            Text(
              s.tr('Leta Tiketi kwa PIN', 'Load Booth Pass with PIN', '使用PIN码导入展位'),
              style: TbfTheme.headingStyle(size: 20),
            ),
            const SizedBox(height: 6),
            Text(
              s.tr(
                'Weka Email/Simu na 6-Digit PIN ya booking yako kutoka website.',
                'Enter your booking Email/Phone and 6-digit PIN from the website receipt.',
                '输入网页端预订回执上的邮箱/手机号和6位PIN码。',
              ),
              style: TbfTheme.bodyStyle(size: 13, color: TbfColors.muted),
            ),
            const SizedBox(height: 14),
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(color: TbfColors.dangerBg, borderRadius: BorderRadius.circular(12)),
                child: Text(_error!, style: TbfTheme.bodyStyle(size: 12.5, color: TbfColors.danger)),
              ),
              const SizedBox(height: 10),
            ],
            TextField(
              controller: _contactCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: s.tr('Email au Simu', 'Email or Phone', '邮箱或手机号'),
                prefixIcon: const Icon(Icons.alternate_email, size: 19),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _pinCtrl,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: const InputDecoration(
                labelText: '6-Digit Security PIN',
                counterText: '',
                prefixIcon: Icon(Icons.lock_outline, size: 19),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _refCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: s.tr('Booking Ref (Hiari)', 'Booking Ref (Optional)', '预订编号（选填）'),
                prefixIcon: const Icon(Icons.qr_code_2, size: 19),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(s.tr('Pakua Tiketi Zote', 'Find & Load Passes', '查找并加载通行证')),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompanyProfileSheet extends StatefulWidget {
  final TbfStore store;
  const _CompanyProfileSheet({required this.store});

  @override
  State<_CompanyProfileSheet> createState() => _CompanyProfileSheetState();
}

class _CompanyProfileSheetState extends State<_CompanyProfileSheet> {
  final _bizCtrl = TextEditingController();
  final _ownerCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  String _sector = kTbfSectors.first;
  String? _error;

  @override
  void initState() {
    super.initState();
    final p = widget.store.profile;
    _bizCtrl.text = p.businessName;
    _ownerCtrl.text = p.contactPerson;
    _phoneCtrl.text = p.phone;
    _emailCtrl.text = p.email;
    if (kTbfSectors.contains(p.sector)) _sector = p.sector;
  }

  @override
  void dispose() {
    _bizCtrl.dispose();
    _ownerCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final s = widget.store.str;
    final biz = _bizCtrl.text.trim();
    final owner = _ownerCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    if (biz.isEmpty || owner.isEmpty || phone.replaceAll(RegExp(r'\D'), '').length < 9 || !email.contains('@')) {
      setState(() => _error = s.tr(
            'Jaza taarifa zote za kampuni sahihi.',
            'Enter valid company name, contact person, phone, and email.',
            '请填写完整有效的公司资料。',
          ));
      return;
    }
    await widget.store.saveProfile(TbfExhibitorProfile(
      businessName: biz,
      contactPerson: owner,
      phone: phone,
      email: email,
      sector: _sector,
    ));
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: TbfColors.primary,
        content: Text(s.tr('Taarifa za kampuni zimehifadhiwa!', 'Company profile updated!', '企业资料已更新！')),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store.str;
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        28 + MediaQuery.viewInsetsOf(context).bottom + MediaQuery.paddingOf(context).bottom,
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
            Text(s.tr('Wasifu wa Kampuni', 'Company Profile', '公司资料'), style: TbfTheme.headingStyle(size: 20)),
            const SizedBox(height: 12),
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(color: TbfColors.dangerBg, borderRadius: BorderRadius.circular(12)),
                child: Text(_error!, style: TbfTheme.bodyStyle(size: 12.5, color: TbfColors.danger)),
              ),
              const SizedBox(height: 10),
            ],
            TextField(controller: _bizCtrl, decoration: InputDecoration(labelText: s.tr('Jina la Kampuni', 'Company Name', '公司名称'))),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _sector,
              items: kTbfSectors
                  .map((sec) => DropdownMenuItem(value: sec, child: Text(sec, overflow: TextOverflow.ellipsis)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _sector = v);
              },
              decoration: InputDecoration(labelText: s.tr('Sekta', 'Sector', '行业')),
            ),
            const SizedBox(height: 10),
            TextField(controller: _ownerCtrl, decoration: InputDecoration(labelText: s.tr('Mhusika', 'Contact Person', '联系人'))),
            const SizedBox(height: 10),
            TextField(controller: _phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone (+255...)')),
            const SizedBox(height: 10),
            TextField(controller: _emailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email Address')),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _save,
              child: Text(s.tr('Hifadhi Mabadiliko', 'Save Changes', '保存修改')),
            ),
          ],
        ),
      ),
    );
  }
}
