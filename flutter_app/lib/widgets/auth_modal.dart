import 'package:flutter/material.dart';
import '../i18n.dart';
import '../state.dart';
import '../theme.dart';

Future<bool?> showAuthModal(
  BuildContext context,
  AppState state, {
  int initialTab = 0,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _AuthModalSheet(state: state, initialTab: initialTab),
  );
}

class _AuthModalSheet extends StatefulWidget {
  final AppState state;
  final int initialTab;

  const _AuthModalSheet({required this.state, required this.initialTab});

  @override
  State<_AuthModalSheet> createState() => _AuthModalSheetState();
}

class _AuthModalSheetState extends State<_AuthModalSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  late int _tab; // 0 = Sign In, 1 = Sign Up
  late int _district;
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  static final _emailRe = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab.clamp(0, 1);
    _district = widget.state.userDistrict;
    if (widget.state.userName != null && widget.state.userName != 'Guest') {
      _nameCtrl.text = widget.state.userName!;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _loading = true);
    String? err;
    if (_tab == 0) {
      err = await widget.state.loginAccount(
        email: _emailCtrl.text,
        password: _passCtrl.text,
      );
    } else {
      err = await widget.state.registerAccount(
        name: _nameCtrl.text,
        email: _emailCtrl.text,
        password: _passCtrl.text,
        district: _district,
      );
    }

    if (!mounted) return;
    setState(() => _loading = false);

    if (err != null) {
      setState(() => _error = err);
    } else {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: AppColors.line,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.deep2, AppColors.leaf],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: Text('🌱', style: TextStyle(fontSize: 20)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'UrbanHeatAI',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                        Text(
                          _tab == 0 ? s.t('auth_subtitle_in') : s.t('auth_subtitle_up'),
                          style: const TextStyle(fontSize: 12.5, color: AppColors.mut),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Segmented control
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.bg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    _SegmentButton(
                      label: s.t('auth_signin'),
                      selected: _tab == 0,
                      onTap: _loading ? null : () => setState(() {
                        _tab = 0;
                        _error = null;
                      }),
                    ),
                    _SegmentButton(
                      label: s.t('auth_signup'),
                      selected: _tab == 1,
                      onTap: _loading ? null : () => setState(() {
                        _tab = 1;
                        _error = null;
                      }),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (_tab == 1) ...[
                TextFormField(
                  controller: _nameCtrl,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: s.t('pr_name'),
                    hintText: 'Ibrokhim',
                    prefixIcon: const Icon(Icons.person_outline, color: AppColors.leaf),
                    filled: true,
                    fillColor: AppColors.bg.withValues(alpha: 0.45),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.line),
                    ),
                  ),
                  validator: (v) {
                    if (_tab == 1 && (v == null || v.trim().isEmpty)) {
                      return s.t('auth_err_name');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: _district,
                  decoration: InputDecoration(
                    labelText: s.t('district'),
                    prefixIcon: const Icon(Icons.location_city_outlined, color: AppColors.leaf),
                    filled: true,
                    fillColor: AppColors.bg.withValues(alpha: 0.45),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.line),
                    ),
                  ),
                  items: List.generate(
                    districts.length,
                    (i) => DropdownMenuItem(value: i, child: Text(s.tTri(districts[i]))),
                  ),
                  onChanged: _loading ? null : (v) => setState(() => _district = v ?? 0),
                ),
                const SizedBox(height: 12),
              ],

              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: s.t('auth_email'),
                  hintText: 'name@example.com',
                  prefixIcon: const Icon(Icons.email_outlined, color: AppColors.leaf),
                  filled: true,
                  fillColor: AppColors.bg.withValues(alpha: 0.45),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.line),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.line),
                  ),
                ),
                validator: (v) {
                  final clean = (v ?? '').trim();
                  if (clean.isEmpty || !_emailRe.hasMatch(clean)) {
                    return s.t('auth_err_email');
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _passCtrl,
                obscureText: _obscure,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _loading ? null : _submit(),
                decoration: InputDecoration(
                  labelText: s.t('auth_password'),
                  prefixIcon: const Icon(Icons.lock_outline, color: AppColors.leaf),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      color: AppColors.mut,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                  filled: true,
                  fillColor: AppColors.bg.withValues(alpha: 0.45),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.line),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.line),
                  ),
                ),
                validator: (v) {
                  if ((v ?? '').length < 6) {
                    return s.t('auth_err_pass');
                  }
                  return null;
                },
              ),

              if (_error != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.dangerBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.dangerInk.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: AppColors.dangerInk, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _error!,
                          style: const TextStyle(
                            color: AppColors.dangerInk,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 18),
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.leaf,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    textStyle: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                  ),
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                        )
                      : Text(_tab == 0 ? s.t('auth_signin_btn') : s.t('auth_signup_btn')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.leaf : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.leaf.withValues(alpha: 0.22),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : AppColors.mut,
            ),
          ),
        ),
      ),
    );
  }
}
