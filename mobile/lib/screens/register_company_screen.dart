import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme.dart';
import '../state/tbf_store.dart';
import '../widgets/language_pill.dart';
import 'login_screen.dart';

/// Standalone Company Registration page (mandatory auth, separate from LoginScreen).
class RegisterCompanyScreen extends StatefulWidget {
  final TbfStore store;
  const RegisterCompanyScreen({super.key, required this.store});

  @override
  State<RegisterCompanyScreen> createState() => _RegisterCompanyScreenState();
}

class _RegisterCompanyScreenState extends State<RegisterCompanyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _bizCtrl = TextEditingController();
  final _ownerCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _bizCtrl.dispose();
    _ownerCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitRegistration() async {
    final s = widget.store.str;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.store.registerAccount(
        businessName: _bizCtrl.text.trim(),
        contactPerson: _ownerCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text,
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => LoginScreen(
            store: widget.store,
            fromLaunch: true,
            registeredNotice: s.tr(
              'Umesajiliwa kikamilifu! Sasa ingia (Login).',
              'Registered! Now login to continue.',
              '注册成功！请立即登录。',
            ),
          ),
        ),
        (_) => false,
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

                const SizedBox(height: 22),

                Text(
                  s.tr('Sajili Kampuni Yako', 'Register Your Company', '登记您的企业'),
                  style: TbfTheme.headingStyle(size: 27, height: 1.12),
                ),
                const SizedBox(height: 6),
                Text(
                  s.tr(
                    'Fungua akaunti ya kampuni yako uanze kubook mabanda na kulipia kupitia Selcom.',
                    'Create your company account to reserve exhibition booths & manage passes.',
                    '创建企业账户以预订展位并管理电子通行证。',
                  ),
                  style: TbfTheme.bodyStyle(size: 13.5, color: TbfColors.muted, height: 1.4),
                ),

                const SizedBox(height: 18),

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
                          controller: _bizCtrl,
                          textCapitalization: TextCapitalization.words,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? s.tr('Weka jina la kampuni', 'Company name required', '请输入公司名称')
                              : null,
                          decoration: InputDecoration(
                            labelText: s.tr('Jina la Kampuni', 'Company Name', '公司名称'),
                            prefixIcon: const Icon(Icons.business_rounded, size: 19),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _ownerCtrl,
                          textCapitalization: TextCapitalization.words,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? s.tr('Weka jina la mhusika', 'Contact name required', '请输入联系人')
                              : null,
                          decoration: InputDecoration(
                            labelText: s.tr('Jina la Mhusika', 'Contact Person', '联系人'),
                            prefixIcon: const Icon(Icons.person_outline_rounded, size: 19),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                          validator: (v) => (v == null || !TbfStore.isValidPhoneInput(v))
                              ? s.tr('Weka namba kamili (mfano +255712345678 au 0712345678)', 'Enter full phone (+255712345678 or 0712345678)', '请输入完整手机号（如 +255712345678）')
                              : null,
                          decoration: InputDecoration(
                            labelText: s.tr('Simu (+255...)', 'Phone (+255...)', '手机号 (+255...)'),
                            prefixIcon: const Icon(Icons.phone_outlined, size: 19),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          validator: (v) => (v == null || !v.contains('@') || !v.contains('.'))
                              ? s.tr('Weka email sahihi', 'Valid email required', '请输入有效邮箱')
                              : null,
                          decoration: InputDecoration(
                            labelText: s.tr('Barua Pepe (Email)', 'Email Address', '电子邮箱'),
                            prefixIcon: const Icon(Icons.email_outlined, size: 19),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _passCtrl,
                          obscureText: _obscure,
                          validator: (v) => (v == null || v.length < 6)
                              ? s.tr('Weka password ya herufi 6+', 'Password must be 6+ characters', '密码至少需6位')
                              : null,
                          decoration: InputDecoration(
                            labelText: s.tr('Password (Herufi 6+)', 'Password (6+ characters)', '密码（至少6位）'),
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
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: _busy ? null : _submitRegistration,
                          child: _busy
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : Text(
                                  s.tr('Fungua Akaunti  →', 'Create Account  →', '创建账户并继续  →'),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      s.tr('Tayari una akaunti au PIN?', 'Already have an account or PIN?', '已有账号或PIN码？'),
                      style: TbfTheme.bodyStyle(size: 13, color: TbfColors.muted),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(builder: (_) => LoginScreen(store: widget.store, fromLaunch: true)),
                        );
                      },
                      child: Text(
                        s.tr('Ingia Hapa', 'Sign In', '立即登录'),
                        style: TbfTheme.bodyStyle(
                          size: 13.5,
                          weight: FontWeight.w800,
                          color: TbfColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 4),
                Center(
                  child: GestureDetector(
                    onTap: () => launchUrl(
                      Uri.parse('https://biasharafestival.co.tz/privacy.html'),
                      mode: LaunchMode.externalApplication,
                    ),
                    child: Text(
                      s.tr(
                        'Kwa kuendelea unakubali Sera ya Faragha na Masharti ya TBF.',
                        'By continuing you agree to TBF Privacy Policy & Terms.',
                        '继续即表示您同意 TBF 隐私政策与服务条款。',
                      ),
                      textAlign: TextAlign.center,
                      style: TbfTheme.bodyStyle(
                        size: 11.5,
                        color: TbfColors.muted,
                      ).copyWith(decoration: TextDecoration.underline),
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
