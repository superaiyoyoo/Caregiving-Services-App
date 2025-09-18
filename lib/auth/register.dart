import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:mobile_assignmt/home/job_provider_home.dart';
import 'package:mobile_assignmt/home/job_seeker_home.dart';
import 'package:mobile_assignmt/theme/app_theme.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;
  String _role = '';
  bool _isAdult = false;

  final Map<String, bool> _careTypes = {
    'Child Care': false,
    'Pet Care': false,
    'Housekeeping': false,
  };

  Future<void> _signUp() async {
    if (_role.isEmpty) {
      setState(() {
        _errorMessage = "Please select a role.";
      });
      return; // Stop the sign-up process
    }

    if (!_careTypes.values.contains(true)) {
      setState(() {
        _errorMessage = "Please select at least one care type.";
      });
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim()
      );

      final List<String> selectedCareTypes = _careTypes.entries
          .where((entry) => entry.value)
          .map((entry) => entry.key)
          .toList();

      await FirebaseFirestore.instance.collection('users').doc(userCredential.user!.uid).set({
        'full_name': _fullNameController.text.trim(),
        'email': _emailController.text.trim(),
        'role': _role,
        'care_types': selectedCareTypes,
        'created_at': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      if (_role == 'seeker') {
        Navigator.push(context, MaterialPageRoute(builder: (context) => const JobSeekerHome()));
      } else if (_role == 'provider') {
        Navigator.push(context, MaterialPageRoute(builder: (context) => const JobProviderHome()));
      }
    } on FirebaseAuthException catch (e) {
      setState(() {
        _errorMessage = e.message;
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _buildRoleSelector() {
    return Row(
      children: [
        _buildRoleButton("Find Care", "provider"),
        const SizedBox(width: 10),
        _buildRoleButton("Find a Job", "seeker"),
      ],
    );
  }

  Widget _buildRoleButton(String label, String value) {
    final bool isSelected = _role == value;
    return Expanded(
      child: OutlinedButton(
        onPressed: () {
          setState(() {
            _role = value;
            _errorMessage = null;
          });
        },
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 25),
          backgroundColor: Colors.white,
          side: BorderSide(color: isSelected ? AppTheme.mainBtnColor : Colors.grey),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppTheme.mainBtnColor : Colors.grey,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildCareTypeSelector() {
    return Column(
      children: [
        Row(
          children: [
            _buildCareTypeButton(Icon(Icons.child_care), "  ", "Child Care"),
            const SizedBox(width: 10),
            _buildCareTypeButton(Icon(Icons.pets), "  ", "Pet Care"),
          ],
        ),
        const SizedBox(height: 10),
        Center(child: _buildCareTypeButton(Icon(Icons.cleaning_services), "  ", "Housekeeping")),
      ],
    );
  }

  Widget _buildCareTypeButton(Icon icon, String blank, String careType) {
    final bool isSelected = _careTypes[careType] ?? false;
    return Expanded(
      child: OutlinedButton(
        onPressed: () {
          setState(() {
            _careTypes[careType] = !isSelected;
            _errorMessage = null;
          });
        },
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 15),
          backgroundColor: Colors.white,
          side: BorderSide(color: isSelected ? AppTheme.mainBtnColor : Colors.grey),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        ),
        child:
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon.icon, color: isSelected ? AppTheme.mainBtnColor : Colors.grey),
            Text(blank),
            Text(
              careType,
              style: TextStyle(
                color: isSelected ? AppTheme.mainBtnColor : Colors.grey,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  RichText _buildRichText(String text) {
    return RichText(
        text: TextSpan(
            children: [
              TextSpan(
                  text: text,
                  style: TextStyle(
                    color: AppTheme.mainFontColor,
                    fontWeight: FontWeight.w600,
                  )
              )
            ]
        )
    );
  }

  InputDecoration _inputDecoration(String hintText) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: Colors.grey),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(10)),
        borderSide: BorderSide(color: Colors.white),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(10)),
        borderSide: BorderSide(color: AppTheme.mainBtnColor),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(10)),
        borderSide: BorderSide(color: AppTheme.errorColor),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(10)),
        borderSide: BorderSide(color: AppTheme.errorColor, width: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Create an Account',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0E0E2C),
                  ),
                ),
                const SizedBox(height: 32),
                _buildRichText('I would like to: '),
                const SizedBox(height: 5),
                _buildRoleSelector(),
                const SizedBox(height: 20),

                _buildRichText(_role == 'provider'
                    ? 'I need help with:'
                    : 'I can provide:'),
                const SizedBox(height: 10),
                _buildCareTypeSelector(),
                const SizedBox(height: 20),

                _buildRichText('Full Name'),
                const SizedBox(height: 5),
                TextFormField(
                  controller: _fullNameController,
                  onEditingComplete: () => FocusScope.of(context).nextFocus(),
                  validator: (val) =>
                  val == null || val.trim().isEmpty ? 'Enter your full name' : null,
                  decoration: _inputDecoration('Your full name'),
                ),
                const SizedBox(height: 16),
                _buildRichText('Email'),
                const SizedBox(height: 5),
                TextFormField(
                  controller: _emailController,
                  onEditingComplete: () => FocusScope.of(context).nextFocus(),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return 'Email is required';
                    final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+');
                    if (!emailRegex.hasMatch(val.trim())) return 'Enter a valid email';
                    return null;
                  },
                  keyboardType: TextInputType.emailAddress,
                  decoration: _inputDecoration('example@gmail.com'),
                ),
                const SizedBox(height: 16),
                _buildRichText('Password'),
                const SizedBox(height: 5),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _signUp(),
                  validator: (val) {
                    if (val == null || val.isEmpty) return 'Password is required';
                    if (val.length < 6) return 'Minimum 6 characters';
                    return null;
                  },
                  decoration: _inputDecoration('Password').copyWith(
                    suffixIcon: IconButton(
                      icon: Icon(_obscurePassword
                          ? Icons.visibility_off
                          : Icons.visibility),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                  ),
                ),
                CheckboxListTile(
                  title: const Text('I verify that I am at least 18 years old.', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  value: _isAdult,
                  onChanged: (val) {
                    setState(() {
                      _isAdult = val ?? false;
                    });
                  },
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: AppTheme.mainBtnColor,
                  checkboxShape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),

                const SizedBox(height: 16),
                if (_errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                ElevatedButton(
                  onPressed: _isLoading || !_isAdult || _role.isEmpty ? null : _signUp,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.mainBtnColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                  ),
                  child: _isLoading
                      ? SizedBox(height: 20, width: 20, child: const CircularProgressIndicator(color: Colors.white))
                      : const Text('SIGN UP'),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("Already have an account? "),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      style: ButtonStyle(
                        foregroundColor: WidgetStateProperty.resolveWith<Color?>(
                              (Set<WidgetState> states) {
                            if (states.contains(WidgetState.hovered)) {
                              return Colors.orangeAccent;
                            }
                            return AppTheme.orangeColor; // Default color
                          },
                        ),
                        overlayColor: WidgetStateProperty.resolveWith<Color?>(
                              (Set<WidgetState> states) {
                            if (states.contains(WidgetState.hovered)) {
                              return Color(0x00FFFFFF); // Hover overlay color
                            }
                            return null; // Default overlay color
                          },
                        ),
                      ),
                      child: Text('Log In', style: TextStyle(decoration: TextDecoration.underline, decorationColor: AppTheme.orangeColor)),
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