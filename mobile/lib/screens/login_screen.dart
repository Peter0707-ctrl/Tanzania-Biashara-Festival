import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../services/platform_bridge.dart';
import '../state/tbf_store.dart';
import '../widgets/language_pill.dart';
import 'main_shell.dart';
import 'register_company_screen.dart';

/// Mandatory Exhibitor Login page (standalone, separate from RegisterCompanyScreen).
class LoginScreen extends StatefulWidget {
  final TbfStore store;
  final bool fromLaunch;
  final String? registeredNotice;

  const LoginScreen({
    super.key,
    required this.store,
    this.fromLaunch = true,
    this.registeredNotice,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _contactCtrl = TextEditingController();
  final _secretCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  bool _obscure = true;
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
    if (widget.registeredNotice != null && widget.registeredNotice!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 5),
            backgroundColor: TbfColors.primary,
            content: Text(
              widget.registeredNotice!,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        );
      });
    }
  }

  @override
  void dispose() {
    _contactCtrl.dispose();
    _secretCtrl.dispose();
    _refCtrl.dispose();
    super.dispose();
  }

  Future<void> _scanQrRef() async {
    final s = widget.store.str;
    try {
      final raw = await PlatformBridge.scanQrCode();
      if (!mounted || raw == null || raw.trim().isEmpty) return;
      final parsed = PlatformBridge.parseTbfQrPayload(raw);
      if (parsed.ref != null && parsed.ref!.isNotEmpty) {
        _refCtrl.text = parsed.ref!;
      }
      if (parsed.pin != null && parsed.pin!.isNotEmpty) {
        _secretCtrl.text = parsed.pin!;
      }
      setState(() => _error = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: TbfColors.primary,
          content: Text(
            parsed.ref != null
                ? '${s.tr("QR imesomwa", "QR scanned", "已扫描")}: ${parsed.ref}'
                : s.tr('QR imesomwa kikamilifu.', 'QR code scanned.', '二维码已扫描。'),
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = s.tr(
          'Scanner haikuweza kufunguka kwenye kifaa hiki. Andika Booking Ref moja kwa moja.',
          'Camera QR scanner unavailable on this device. Please type your Booking Ref manually.',
          '当前设备暂不支持扫码，请手动输入预订编号。',
        );
      });
    }
  }

  void _fillSampleAccount() {
    _contactCtrl.text = TbfStore.sampleEmail;
    _secretCtrl.text = TbfStore.samplePassword;
    _refCtrl.clear();
    setState(() {
      _obscure = false;
      _error = null;
    });
  }

  Future<void> _submitSignIn() async {
    final s = widget.store.str;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final contact = _contactCtrl.text.trim();
    final secret = _secretCtrl.text;
    final ref = _refCtrl.text.trim().toUpperCase();

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.store.loginAccount(
        identifier: contact,
        secret: secret,
        ref: ref.isNotEmpty ? ref : null,
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => MainShell(store: widget.store)),
        (_) => false,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: TbfColors.primary,
          content: Text(
            s.tr(
              'Karibu! Umeingia kikamilifu.',
              'Signed in successfully!',
              '登录成功！',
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
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: TbfColors.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      'Biashara Festival',
                      style: TbfTheme.headingStyle(size: 19, color: TbfColors.primary),
                    ),
                    const Spacer(),
                    TbfLanguagePill(
                      store: widget.store,
                      onChanged: () => setState(() {}),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                Text(
                  s.tr('Ingia Kwenye Akaunti', 'Sign In to Continue', '登录参展商账号'),
                  style: TbfTheme.headingStyle(size: 27, height: 1.12),
                ),
                const SizedBox(height: 6),
                Text(
                  s.tr(
                    'Tumia Email au Simu pamoja na Password yako (au 6-Digit Booking PIN) kuingia.',
                    'Enter your Email or Phone and Password (or 6-Digit Booking PIN) to continue.',
                    '请输入注册邮箱/手机号及密码（或6位预订PIN码）登录。',
                  ),
                  style: TbfTheme.bodyStyle(size: 13.5, color: TbfColors.muted, height: 1.4),
                ),

                const SizedBox(height: 20),

                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: TbfColors.surface,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: TbfColors.cardShadow,
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (widget.registeredNotice != null &&
                            widget.registeredNotice!.isNotEmpty &&
                            _error == null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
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
                                    widget.registeredNotice!,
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
                          const SizedBox(height: 14),
                        ],
                        if (_error != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: TbfColors.dangerBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _error!,
                              style: TbfTheme.bodyStyle(size: 12.5, color: TbfColors.danger),
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        TextFormField(
                          controller: _contactCtrl,
                          keyboardType: TextInputType.emailAddress,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? s.tr('Weka Email au Simu', 'Email or phone required', '请输入邮箱或手机号')
                              : null,
                          decoration: InputDecoration(
                            labelText: s.tr('Email au Namba ya Simu', 'Email or Phone Number', '邮箱或手机号'),
                            hintText: 'info@company.co.tz / +2557...',
                            prefixIcon: const Icon(Icons.alternate_email, size: 19),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _secretCtrl,
                          obscureText: _obscure,
                          validator: (v) => (v == null || v.trim().length < 4)
                              ? s.tr('Weka Password au PIN sahihi', 'Password or 6-digit PIN required', '请输入密码或PIN码')
                              : null,
                          decoration: InputDecoration(
                            labelText: s.tr('Password au 6-Digit PIN', 'Password or 6-Digit PIN', '密码或6位PIN码'),
                            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 19),
                            suffixIcon: IconButton(
                              onPressed: () => setState(() => _obscure = !_obscure),
                              icon: Icon(
                                _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                size: 19,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _refCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: InputDecoration(
                            labelText: s.tr('Booking Ref (Hiari kama una PIN)', 'Booking Ref (Optional for PIN)', '预订编号（使用PIN登录时选填）'),
                            prefixIcon: IconButton(
                              onPressed: _busy ? null : _scanQrRef,
                              tooltip: s.tr('Scan QR Code', 'Scan QR Code', '扫描二维码'),
                              icon: const Icon(Icons.qr_code_scanner_rounded, size: 20, color: TbfColors.primary),
                            ),
                            suffixIcon: Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: TextButton.icon(
                                onPressed: _busy ? null : _scanQrRef,
                                style: TextButton.styleFrom(
                                  foregroundColor: TbfColors.primary,
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                ),
                                icon: const Icon(Icons.qr_code_2_rounded, size: 17),
                                label: Text(
                                  s.tr('Scan', 'Scan QR', '扫码'),
                                  style: TbfTheme.bodyStyle(
                                    size: 12,
                                    weight: FontWeight.w600,
                                    color: TbfColors.primary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: _busy ? null : _submitSignIn,
                          child: _busy
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : Text(s.tr('Ingia Sasa  →', 'Sign In  →', '立即登录  →')),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      s.tr('Huna akaunti bado?', 'New company?', '还没有账号？'),
                      style: TbfTheme.bodyStyle(size: 13, color: TbfColors.muted),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(builder: (_) => RegisterCompanyScreen(store: widget.store)),
                        );
                      },
                      child: Text(
                        s.tr('Sajili Kampuni', 'Register Company', '立即注册企业'),
                        style: TbfTheme.bodyStyle(
                          size: 13.5,
                          weight: FontWeight.w800,
                          color: TbfColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 6),

                Center(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _fillSampleAccount,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      shape: const StadiumBorder(),
                      backgroundColor: TbfColors.surface,
                    ),
                    icon: const Icon(Icons.verified_user_outlined, size: 16),
                    label: Text(
                      s.tr('Jaza Sample Account (Demo)', 'Fill Sample Account (Demo)', '一键填充示例账号'),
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
          ),
        ),
      ),
    );
  }
}
