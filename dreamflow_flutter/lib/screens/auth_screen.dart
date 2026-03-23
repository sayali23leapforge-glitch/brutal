import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';
import '../controllers/app_controller.dart';
import 'terms_screen.dart';
import 'privacy_policy_screen.dart';

class AuthScreen extends StatefulWidget {
  final VoidCallback onAuthComplete;
  final bool startInLoginMode;

  const AuthScreen({
    super.key,
    required this.onAuthComplete,
    this.startInLoginMode = false,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool isSignUp = true;
  bool useEmail = true;
  bool showOtp = false;
  bool showPassword = false;
  bool showConfirmPassword = false;

  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final phoneController = TextEditingController();
  final otpController = TextEditingController();

  String countryCode = '+1';
  final countryCodes = [
    '+1 (United States)',
    '+44 (United Kingdom)',
    '+91 (India)',
    '+86 (China)',
  ];

  @override
  void initState() {
    super.initState();
    isSignUp = !widget.startInLoginMode;
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    phoneController.dispose();
    otpController.dispose();
    super.dispose();
  }

  bool get isFormValid {
    if (useEmail) {
      if (isSignUp) {
        return emailController.text.isNotEmpty &&
            passwordController.text.isNotEmpty &&
            confirmPasswordController.text.isNotEmpty &&
            passwordController.text == confirmPasswordController.text;
      }
      return emailController.text.isNotEmpty &&
          passwordController.text.isNotEmpty;
    } else {
      if (showOtp) {
        return otpController.text.length == 6;
      }
      return phoneController.text.length >= 10;
    }
  }

  Future<void> _startSignupLegalFlow() async {
    final termsAccepted =
        await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (context) => TermsScreen(
              isSignupFlow: true,
              onAccept: () => Navigator.pop(context, true),
            ),
          ),
        ) ??
        false;

    if (!termsAccepted || !mounted) {
      return;
    }

    final privacyAccepted =
        await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (context) => PrivacyPolicyScreen(
              isSignupFlow: true,
              onAccept: () => Navigator.pop(context, true),
            ),
          ),
        ) ??
        false;

    if (!privacyAccepted || !mounted) {
      return;
    }

    widget.onAuthComplete();
  }

  void handleSubmit() async {
    final controller = Get.find<AppController>();

    if (useEmail && !showOtp) {
      // Email signup/login
      if (isSignUp) {
        // Sign up
        if (passwordController.text != confirmPasswordController.text) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Passwords do not match')),
          );
          return;
        }

        final success = await controller.signUpWithEmail(
          emailController.text.trim(),
          passwordController.text,
        );

        if (success) {
          await _startSignupLegalFlow();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(controller.errorMessage.value)),
          );
        }
      } else {
        // Login
        final success = await controller.loginWithEmail(
          emailController.text.trim(),
          passwordController.text,
        );

        if (success) {
          // Login goes directly to main app
          controller.currentScreen.value = 'main';
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(controller.errorMessage.value)),
          );
        }
      }
    } else if (useEmail && showOtp) {
      if (isSignUp) {
        await _startSignupLegalFlow();
      } else {
        widget.onAuthComplete();
      }
    } else if (!useEmail && !showOtp) {
      // Phone auth - send OTP
      if (phoneController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a phone number')),
        );
        return;
      }

      // Extract just the country code (e.g., +1 from "+1 (United States)")
      final countryCodeOnly = countryCode.split(' ')[0];
      // Combine with phone number, removing any spaces
      final phoneNumberOnly = phoneController.text.replaceAll(' ', '').trim();
      final phoneWithCountry = '$countryCodeOnly$phoneNumberOnly';

      print(
        'DEBUG: Sending OTP to: $phoneWithCountry (country: $countryCodeOnly, number: $phoneNumberOnly)',
      );

      final success = await controller.sendPhoneOTP(phoneWithCountry);

      if (success) {
        setState(() => showOtp = true);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('OTP sent to your phone')));
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(controller.errorMessage.value)));
      }
    } else if (!useEmail && showOtp) {
      // Phone auth - verify OTP
      if (otpController.text.isEmpty || otpController.text.length != 6) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a valid 6-digit OTP')),
        );
        return;
      }

      final success = await controller.verifyPhoneOTP(otpController.text);

      if (success) {
        if (isSignUp) {
          await _startSignupLegalFlow();
        } else {
          widget.onAuthComplete();
        }
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(controller.errorMessage.value)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              SizedBox(height: MediaQuery.of(context).padding.top + 32),
              Text(
                isSignUp ? 'Create Account' : 'Welcome Back',
                style: Theme.of(context).textTheme.displaySmall,
              ),
              const SizedBox(height: 8),
              Text(
                isSignUp
                    ? 'Join Dream Flow to get started'
                    : 'Log in to continue',
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge!.copyWith(color: AppColors.gray500),
              ),
              const SizedBox(height: 32),

              // Auth Method Segmented Control
              Container(
                decoration: BoxDecoration(
                  color: AppColors.gray100,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() {
                          useEmail = true;
                          showOtp = false;
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 16,
                          ),
                          decoration: BoxDecoration(
                            color: useEmail
                                ? AppColors.white
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: useEmail
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.08),
                                      blurRadius: 2,
                                      offset: const Offset(0, 1),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.mail_outline,
                                size: 18,
                                color: useEmail
                                    ? AppColors.black
                                    : AppColors.gray500,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Email',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: useEmail
                                      ? AppColors.black
                                      : AppColors.gray500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() {
                          useEmail = false;
                          showOtp = false;
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 16,
                          ),
                          decoration: BoxDecoration(
                            color: !useEmail
                                ? AppColors.white
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: !useEmail
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.08),
                                      blurRadius: 2,
                                      offset: const Offset(0, 1),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.phone_outlined,
                                size: 18,
                                color: !useEmail
                                    ? AppColors.black
                                    : AppColors.gray500,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Phone',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: !useEmail
                                      ? AppColors.black
                                      : AppColors.gray500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Form
              if (useEmail) ...[
                // Email field
                Text(
                  'Email Address',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: emailController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'your@email.com',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.gray200,
                        width: 2,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.gray200,
                        width: 2,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.black,
                        width: 2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Password field
                Text('Password', style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                TextField(
                  controller: passwordController,
                  onChanged: (_) => setState(() {}),
                  obscureText: !showPassword,
                  decoration: InputDecoration(
                    hintText: '••••••••',
                    suffixIcon: IconButton(
                      icon: Icon(
                        showPassword ? Icons.visibility : Icons.visibility_off,
                        color: AppColors.gray400,
                      ),
                      onPressed: () =>
                          setState(() => showPassword = !showPassword),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.gray200,
                        width: 2,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.gray200,
                        width: 2,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.black,
                        width: 2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Confirm Password (only for signup)
                if (isSignUp) ...[
                  Text(
                    'Confirm Password',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: confirmPasswordController,
                    onChanged: (_) => setState(() {}),
                    obscureText: !showConfirmPassword,
                    decoration: InputDecoration(
                      hintText: '••••••••',
                      suffixIcon: IconButton(
                        icon: Icon(
                          showConfirmPassword
                              ? Icons.visibility
                              : Icons.visibility_off,
                          color: AppColors.gray400,
                        ),
                        onPressed: () => setState(
                          () => showConfirmPassword = !showConfirmPassword,
                        ),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: AppColors.gray200,
                          width: 2,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: AppColors.gray200,
                          width: 2,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: AppColors.black,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ],
              ] else ...[
                if (!showOtp) ...[
                  // Country Code
                  Text(
                    'Country Code',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.gray200, width: 2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DropdownButton<String>(
                      value: countryCode,
                      isExpanded: true,
                      underline: const SizedBox(),
                      items: countryCodes.map((code) {
                        return DropdownMenuItem(
                          value: code.split(' ')[0],
                          child: Text(code),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => countryCode = value);
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Phone Number
                  Text(
                    'Phone Number',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: phoneController,
                    onChanged: (_) => setState(() {}),
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      hintText: '(555) 123-4567',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: AppColors.gray200,
                          width: 2,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: AppColors.gray200,
                          width: 2,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: AppColors.black,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  Text(
                    'Enter OTP',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'We sent a code to $countryCode ${phoneController.text}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: otpController,
                    onChanged: (value) {
                      if (value.length > 6) {
                        otpController.text = value.substring(0, 6);
                      }
                      setState(() {});
                    },
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 24, letterSpacing: 8),
                    decoration: InputDecoration(
                      hintText: '000000',
                      counter: const SizedBox(),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: AppColors.gray200,
                          width: 2,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: AppColors.gray200,
                          width: 2,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: AppColors.black,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 32),

              // Submit Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isFormValid ? handleSubmit : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.black,
                    foregroundColor: AppColors.white,
                    disabledBackgroundColor: AppColors.gray300,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        isSignUp ? 'Create Account' : 'Continue',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward, size: 20),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Toggle signup/login
              Center(
                child: GestureDetector(
                  onTap: () => setState(() => isSignUp = !isSignUp),
                  child: RichText(
                    text: TextSpan(
                      text: isSignUp
                          ? 'Already have an account? '
                          : 'Don\'t have an account? ',
                      style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                        color: AppColors.gray500,
                      ),
                      children: [
                        TextSpan(
                          text: isSignUp ? 'Log in' : 'Sign up',
                          style: Theme.of(context).textTheme.bodyMedium!
                              .copyWith(
                                color: AppColors.black,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(height: MediaQuery.of(context).padding.bottom + 32),
            ],
          ),
        ),
      ),
    );
  }
}
