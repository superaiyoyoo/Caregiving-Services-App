import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../Theme/app_theme.dart';

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({Key? key}) : super(key: key);

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController currentPasswordController = TextEditingController();
  final TextEditingController newPasswordController = TextEditingController();
  final TextEditingController confirmPasswordController = TextEditingController();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _isLoading = false;

  // Visibility toggles
  bool _isCurrentPasswordVisible = false;
  bool _isNewPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;

  Future<void> _changePassword() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      User user = _auth.currentUser!;
      String email = user.email!;
      String currentPassword = currentPasswordController.text;
      String newPassword = newPasswordController.text;

      AuthCredential credential = EmailAuthProvider.credential(
        email: email,
        password: currentPassword,
      );

      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Password changed successfully")),
      );
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      String message = "An error occurred.";
      if (e.code == 'wrong-password') {
        message = "Current password is incorrect.";
      } else if (e.code == 'weak-password') {
        message = "Password is too weak.";
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    currentPasswordController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text("Change Password", style: TextStyle(color: AppTheme.whiteColor)),
        backgroundColor: AppTheme.mainBtnColor,
        leading: BackButton(color: AppTheme.whiteColor),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildLabel('Current Password'),
              _buildTextField(
                currentPasswordController,
                validator: _validateCurrentPassword,
                hintText: "Enter your current password",
                obscureText: !_isCurrentPasswordVisible,
                isVisible: _isCurrentPasswordVisible,
                onToggleVisibility: () {
                  setState(() => _isCurrentPasswordVisible = !_isCurrentPasswordVisible);
                },
              ),
              _buildLabel('New Password'),
              _buildTextField(
                newPasswordController,
                validator: _validateNewPassword,
                hintText: "Enter a new password",
                obscureText: !_isNewPasswordVisible,
                isVisible: _isNewPasswordVisible,
                onToggleVisibility: () {
                  setState(() => _isNewPasswordVisible = !_isNewPasswordVisible);
                },
              ),
              _buildLabel('Confirm New Password'),
              _buildTextField(
                confirmPasswordController,
                validator: _validateConfirmPassword,
                hintText: "Re-enter new password",
                obscureText: !_isConfirmPasswordVisible,
                isVisible: _isConfirmPasswordVisible,
                onToggleVisibility: () {
                  setState(() => _isConfirmPasswordVisible = !_isConfirmPasswordVisible);
                },
              ),
              Container(height: 100),
              Container(
                child: _isLoading
                    ? CircularProgressIndicator()
                    : ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.mainBtnColor,
                    padding: EdgeInsets.symmetric(vertical: 23, horizontal: 25),
                  ),
                  onPressed: _changePassword,
                  child: Text("Update Password", style: TextStyle(color: AppTheme.whiteColor)),
                ),
              )

            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
  );

  Widget _buildTextField(
      TextEditingController controller, {
        int maxLines = 1,
        String? Function(String?)? validator,
        String? hintText,
        bool obscureText = true,
        required VoidCallback onToggleVisibility,
        required bool isVisible,
      }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      obscureText: obscureText,
      decoration: InputDecoration(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(30)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(30)),
          borderSide: BorderSide(color: Colors.grey),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(30)),
          borderSide: BorderSide(color: Colors.blue),
        ),
        filled: true,
        fillColor: AppTheme.whiteColor,
        hintText: hintText,
        suffixIcon: IconButton(
          icon: Icon(isVisible ? Icons.visibility : Icons.visibility_off),
          onPressed: onToggleVisibility,
        ),
      ),
      validator: validator,
    );
  }

  String? _validateCurrentPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your current password';
    }
    return null;
  }

  String? _validateNewPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter a new password';
    }
    if(value == currentPasswordController.text){
      return 'New password cannot be the same as the current password';
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please re-enter new password';
    }
    if (value != newPasswordController.text) {
      return 'Passwords do not match';
    }
    return null;
  }
}
