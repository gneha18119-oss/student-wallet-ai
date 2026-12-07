import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/wallet_store.dart';
import 'home_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({
    super.key,
    required this.store,
  });

  final WalletStore store;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService().authChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.data != null) {
          return HomeScreen(store: store);
        }

        return AuthScreen(store: store);
      },
    );
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.store,
  });

  final WalletStore store;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _auth = AuthService();
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _signup = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_email.text.trim().isEmpty ||
        !_email.text.contains('@') ||
        _password.text.length < 6) {
      setState(() {
        _error =
            'Enter a valid email and a password of at least 6 characters.';
      });
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      if (_signup) {
        await _auth.signUp(
          _email.text,
          _password.text,
        );
      } else {
        await _auth.signIn(
          _email.text,
          _password.text,
        );
      }
    } on FirebaseAuthException catch (e) {
      setState(() {
        _error = e.message ?? e.code;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  Future<void> _reset() async {
    if (_email.text.trim().isEmpty) {
      setState(() {
        _error = 'Enter your email first.';
      });
      return;
    }

    try {
      await _auth.sendPasswordReset(_email.text);

      if (mounted) {
        _message('Password reset email sent.');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
        });
      }
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 440,
            ),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.account_balance_wallet,
                      size: 58,
                      color: Color(0xFF6254D9),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Student Wallet AI',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      _signup ? 'Create account' : 'Welcome back',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _password,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Password (minimum 6 characters)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          _error!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: _busy
                          ? const CircularProgressIndicator()
                          : Text(_signup ? 'Sign up' : 'Sign in'),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _signup = !_signup;
                          _error = null;
                        });
                      },
                      child: Text(
                        _signup
                            ? 'Already have an account? Sign in'
                            : 'Create new account',
                      ),
                    ),
                    TextButton(
                      onPressed: _reset,
                      child: const Text('Forgot password?'),
                    ),
                    const Divider(),
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PhoneOtpScreen(
                              auth: _auth,
                            ),
                          ),
                        );
                      },
                      child: const Text('Continue with phone OTP'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PhoneOtpScreen extends StatefulWidget {
  const PhoneOtpScreen({
    super.key,
    required this.auth,
  });

  final AuthService auth;

  @override
  State<PhoneOtpScreen> createState() => _PhoneOtpScreenState();
}

class _PhoneOtpScreenState extends State<PhoneOtpScreen> {
  final phone = TextEditingController();
  final code = TextEditingController();

  String? verificationId;
  String? error;
  bool busy = false;

  @override
  void dispose() {
    phone.dispose();
    code.dispose();
    super.dispose();
  }

  Future<void> send() async {
    setState(() {
      busy = true;
      error = null;
    });

    try {
      await widget.auth.sendPhoneOtp(
        phoneNumber: phone.text.trim(),
        onCodeSent: (id) {
          if (mounted) {
            setState(() {
              verificationId = id;
            });
          }
        },
        onError: (message) {
          if (mounted) {
            setState(() {
              error = message;
            });
          }
        },
      );
    } catch (e) {
      setState(() {
        error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  Future<void> verify() async {
    if (verificationId == null) return;

    setState(() {
      busy = true;
    });

    try {
      await widget.auth.verifyPhoneOtp(
        verificationId!,
        code.text.trim(),
      );

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() {
        error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Phone verification'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone number with country code, e.g. +91...',
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: busy ? null : send,
              child: const Text('Send OTP'),
            ),
            if (verificationId != null) ...[
              TextField(
                controller: code,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: '6-digit OTP',
                ),
              ),
              FilledButton(
                onPressed: busy ? null : verify,
                child: const Text('Verify OTP'),
              ),
            ],
            if (error != null)
              Text(
                error!,
                style: const TextStyle(color: Colors.red),
              ),
          ],
        ),
      ),
    );
  }
}
