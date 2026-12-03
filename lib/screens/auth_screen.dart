import 'package:flutter/material.dart';

import '../state/gym_store.dart';
import '../theme/app_theme.dart';

class AuthScreen extends StatefulWidget {
  final GymStore store;
  const AuthScreen({super.key, required this.store});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late bool _isRegisterMode;
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  bool _obscurePass = true;
  bool _rememberSession = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // On first launch (no users created yet), open directly on "Crear mi primer usuario"
    _isRegisterMode = !widget.store.hasRegisteredUsers;
    if (widget.store.users.length == 1) {
      _emailCtrl.text = widget.store.users.first.email;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _error = null;
      _submitting = true;
    });

    AuthResult result;
    if (_isRegisterMode) {
      if (_passCtrl.text != _confirmPassCtrl.text) {
        setState(() {
          _error = 'Las contraseñas no coinciden.';
          _submitting = false;
        });
        return;
      }
      result = await widget.store.registerUser(
        name: _nameCtrl.text,
        email: _emailCtrl.text,
        password: _passCtrl.text,
        rememberSession: _rememberSession,
      );
    } else {
      result = await widget.store.login(
        email: _emailCtrl.text,
        password: _passCtrl.text,
        rememberSession: _rememberSession,
      );
    }

    if (!mounted) return;
    setState(() {
      _submitting = false;
      if (!result.ok) {
        _error = result.error;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasUsers = widget.store.hasRegisteredUsers;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Brand Hero
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.secondary],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.28),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'GF',
                    style: TextStyle(
                      color: Color(0xFF04120A),
                      fontWeight: FontWeight.w900,
                      fontSize: 28,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'GymFlow',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _isRegisterMode
                      ? (hasUsers
                          ? 'Crea una cuenta nueva en este dispositivo'
                          : 'Crea tu primer usuario para proteger tus rutinas')
                      : 'Inicia sesión para ver tus rutinas y progreso',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 24),

                // Mode Switcher when at least one user exists
                if (hasUsers) ...[
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        _ModeTab(
                          label: 'Iniciar sesión',
                          selected: !_isRegisterMode,
                          onTap: () => setState(() {
                            _isRegisterMode = false;
                            _error = null;
                          }),
                        ),
                        _ModeTab(
                          label: 'Crear cuenta',
                          selected: _isRegisterMode,
                          onTap: () => setState(() {
                            _isRegisterMode = true;
                            _error = null;
                          }),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Auth Form Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _isRegisterMode
                                  ? Icons.person_add_alt_1_rounded
                                  : Icons.lock_outline_rounded,
                              color: AppColors.primary,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _isRegisterMode
                                    ? (hasUsers
                                        ? 'Registro de usuario'
                                        : 'Configura tu primer usuario')
                                    : 'Acceso seguro',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (_isRegisterMode) ...[
                          TextField(
                            controller: _nameCtrl,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Tu nombre',
                              hintText: 'Ej. Boris',
                              prefixIcon: Icon(Icons.badge_outlined, size: 19),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Correo o nombre de usuario',
                            hintText: 'ej. boris@gmail.com',
                            prefixIcon:
                                Icon(Icons.alternate_email_rounded, size: 19),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _passCtrl,
                          obscureText: _obscurePass,
                          textInputAction: _isRegisterMode
                              ? TextInputAction.next
                              : TextInputAction.done,
                          onSubmitted: (_) {
                            if (!_isRegisterMode) _submit();
                          },
                          decoration: InputDecoration(
                            labelText: 'Contraseña',
                            hintText: 'Mínimo 4 caracteres',
                            prefixIcon:
                                const Icon(Icons.key_rounded, size: 19),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePass
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 19,
                                color: AppColors.textSecondary,
                              ),
                              onPressed: () => setState(
                                () => _obscurePass = !_obscurePass,
                              ),
                            ),
                          ),
                        ),
                        if (_isRegisterMode) ...[
                          const SizedBox(height: 12),
                          TextField(
                            controller: _confirmPassCtrl,
                            obscureText: _obscurePass,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _submit(),
                            decoration: const InputDecoration(
                              labelText: 'Confirmar contraseña',
                              prefixIcon:
                                  Icon(Icons.verified_user_outlined, size: 19),
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        CheckboxListTile(
                          value: _rememberSession,
                          onChanged: (v) =>
                              setState(() => _rememberSession = v ?? true),
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          activeColor: AppColors.primary,
                          checkColor: const Color(0xFF04120A),
                          title: const Text(
                            'Mantener sesión abierta en este dispositivo',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 6),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.coralSoft,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: AppColors.coral.withOpacity(0.5)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.error_outline_rounded,
                                    size: 16, color: AppColors.coral),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _error!,
                                    style: const TextStyle(
                                      color: AppColors.coral,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _submitting ? null : _submit,
                            icon: _submitting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Color(0xFF04120A),
                                    ),
                                  )
                                : Icon(_isRegisterMode
                                    ? Icons.rocket_launch_rounded
                                    : Icons.login_rounded),
                            label: Text(
                              _isRegisterMode
                                  ? 'Crear usuario y entrar'
                                  : 'Entrar a GymFlow',
                            ),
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
                    const Icon(Icons.shield_outlined,
                        size: 14, color: AppColors.textMuted),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Contraseña cifrada (SHA-256) · Datos privados por usuario',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textMuted.withOpacity(0.95),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModeTab({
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
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.primarySoft : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
