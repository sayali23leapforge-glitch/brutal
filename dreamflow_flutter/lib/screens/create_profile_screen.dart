import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../theme/app_theme.dart';
import '../models/user.dart';
import '../controllers/app_controller.dart';
import 'privacy_policy_screen.dart';
import 'terms_screen.dart';

class CreateProfileScreen extends StatefulWidget {
  final Function(User) onProfileCreated;

  const CreateProfileScreen({Key? key, required this.onProfileCreated}) : super(key: key);

  @override
  State<CreateProfileScreen> createState() => _CreateProfileScreenState();
}

class _CreateProfileScreenState extends State<CreateProfileScreen> {
  List<File> photoFiles = [];  // Store actual image files
  final usernameController = TextEditingController();
  final bioController = TextEditingController();
  DateTime? selectedBirthdate;
  String? selectedGender;
  bool showAgeError = false;
  final ImagePicker _imagePicker = ImagePicker();
  
  // Privacy & Terms acceptance
  bool privacyAccepted = false;
  bool termsAccepted = false;
  int signupStep = 0; // 0 = privacy, 1 = terms, 2 = profile

  @override
  void initState() {
    super.initState();
    // Show privacy policy first when screen loads
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted && !privacyAccepted) {
        _showPrivacyPolicy();
      }
    });
  }

  void _showPrivacyPolicy() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PrivacyPolicyScreen(
          isSignupFlow: true,
          onAccept: () {
            Navigator.pop(context);
            setState(() {
              privacyAccepted = true;
            });
            // Show terms after privacy
            Future.delayed(const Duration(milliseconds: 300), _showTermsConditions);
          },
        ),
      ),
    );
  }

  void _showTermsConditions() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TermsScreen(
          isSignupFlow: true,
          onAccept: () {
            Navigator.pop(context);
            setState(() {
              termsAccepted = true;
            });
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    usernameController.dispose();
    bioController.dispose();
    super.dispose();
  }

  int calculateAge(DateTime birthDate) {
    final today = DateTime.now();
    int age = today.year - birthDate.year;
    if (today.month < birthDate.month || (today.month == birthDate.month && today.day < birthDate.day)) {
      age--;
    }
    return age;
  }

  Future<void> pickImage() async {
    try {
      final List<XFile> pickedFiles = await _imagePicker.pickMultiImage(
        imageQuality: 85,
        limit: 9 - photoFiles.length,  // Allow picking up to 9 total
      );
      
      if (pickedFiles.isNotEmpty) {
        setState(() {
          for (var file in pickedFiles) {
            if (photoFiles.length < 9) {
              photoFiles.add(File(file.path));
            }
          }
        });
      }
    } catch (e) {
      print('Error picking images: $e');
    }
  }

  bool get isFormValid {
    return photoFiles.length >= 6 && usernameController.text.isNotEmpty && selectedBirthdate != null && calculateAge(selectedBirthdate!) >= 18;
  }

  void handleSubmit() async {
    // Check if privacy and terms are accepted
    if (!privacyAccepted || !termsAccepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You must accept Privacy Policy and Terms & Conditions to continue'),
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    if (calculateAge(selectedBirthdate!) < 18) {
      setState(() => showAgeError = true);
      return;
    }

    final controller = Get.find<AppController>();
    
    try {
      // Show loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      // Upload photos to Firebase Storage and get URLs
      final photoUrls = await controller.uploadPhotos(photoFiles);
      
      if (photoUrls.isEmpty && photoFiles.isNotEmpty) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to upload photos')),
        );
        return;
      }
      
      final user = User(
        username: usernameController.text,
        age: calculateAge(selectedBirthdate!),
        birthdate: selectedBirthdate.toString().split(' ')[0],
        photos: photoUrls,  // Use URLs instead of file paths
        bio: bioController.text.isNotEmpty ? bioController.text : null,
        gender: selectedGender,
        averageRating: 0,
        totalRatings: 0,
        dailyRatingsLeft: 15,
        isPremium: false,
        followers: [],
        following: [],
      );

      // DEBUG: Log profile creation data
      print('=== PROFILE CREATION DEBUG ===');
      print('Selected Birthdate DateTime: $selectedBirthdate');
      print('Formatted Birthdate String: ${selectedBirthdate.toString().split(' ')[0]}');
      print('Calculated Age: ${calculateAge(selectedBirthdate!)}');
      print('Bio: ${bioController.text}');
      print('Gender: $selectedGender');
      print('==============================');

      // IMPORTANT: Wait for profile to be saved to Firebase BEFORE navigating
      final saved = await controller.saveUserProfile(user);
      
      Navigator.pop(context); // Close loading dialog

      if (!saved) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(controller.errorMessage.value.isNotEmpty ? controller.errorMessage.value : 'Failed to save profile')),
        );
        return;
      }
      
      // Only after save is complete, trigger the callback and navigation
      widget.onProfileCreated(user);
    } catch (e) {
      Navigator.pop(context); // Close loading dialog
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final age = selectedBirthdate != null ? calculateAge(selectedBirthdate!) : 0;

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
              Text('Create Profile', style: Theme.of(context).textTheme.displaySmall),
              const SizedBox(height: 8),
              Text('Complete your profile to get started',
                  style: Theme.of(context).textTheme.bodyLarge!.copyWith(color: AppColors.gray500)),
              const SizedBox(height: 32),

              // Photos Section
              Text('Photos (${photoFiles.length}/9)', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 4),
              Text('Minimum 6 required', style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 12),

              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1,
                ),
                itemCount: photoFiles.length < 9 ? photoFiles.length + 1 : photoFiles.length,
                itemBuilder: (context, index) {
                  if (index < photoFiles.length) {
                    return GestureDetector(
                      onLongPress: () => setState(() => photoFiles.removeAt(index)),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          image: DecorationImage(
                            image: FileImage(photoFiles[index]),
                            fit: BoxFit.cover,
                          ),
                        ),
                        child: Stack(
                          children: [
                            Positioned(
                              top: 4,
                              right: 4,
                              child: GestureDetector(
                                onTap: () => setState(() => photoFiles.removeAt(index)),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.7),
                                    shape: BoxShape.circle,
                                  ),
                                  padding: const EdgeInsets.all(4),
                                  child: const Icon(Icons.close, color: AppColors.white, size: 12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  } else {
                    return GestureDetector(
                      onTap: pickImage,
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.gray300, width: 2, style: BorderStyle.solid),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Center(
                          child: Icon(Icons.add, color: AppColors.gray300, size: 32),
                        ),
                      ),
                    );
                  }
                },
              ),

              if (photoFiles.length < 6)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.info, size: 14, color: AppColors.gray500),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Add at least 6 photos to continue',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 24),

              // Username
              Text('Username *', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              TextField(
                controller: usernameController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Choose a username',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.gray200, width: 2),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.black, width: 2),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Birthdate
              Text('Birthdate *', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: DateTime(2000),
                    firstDate: DateTime(1950),
                    lastDate: DateTime.now(),
                  );
                  if (date != null) {
                    setState(() {
                      selectedBirthdate = date;
                      showAgeError = false;
                    });
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.gray200, width: 2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        selectedBirthdate == null
                            ? 'Select date'
                            : '${selectedBirthdate!.year}-${selectedBirthdate!.month.toString().padLeft(2, '0')}-${selectedBirthdate!.day.toString().padLeft(2, '0')}',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const Icon(Icons.calendar_today, color: AppColors.gray400),
                    ],
                  ),
                ),
              ),

              if (showAgeError)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('Must be 18 years old',
                      style: Theme.of(context).textTheme.bodySmall!.copyWith(color: AppColors.red)),
                ),

              if (selectedBirthdate != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('Age: $age',
                      style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: AppColors.gray600)),
                ),

              const SizedBox(height: 20),

              // Gender
              Text('Gender (Optional)', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.gray200, width: 2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: DropdownButton<String>(
                  value: selectedGender,
                  isExpanded: true,
                  underline: const SizedBox(),
                  items: ['Prefer not to say', 'Male', 'Female', 'Other']
                      .map((g) => DropdownMenuItem(
                            value: g == 'Prefer not to say' ? null : g.toLowerCase(),
                            child: Text(g),
                          ))
                      .toList(),
                  onChanged: (value) => setState(() => selectedGender = value),
                ),
              ),

              const SizedBox(height: 20),

              // Bio
              Text('Bio (Optional)', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              TextField(
                controller: bioController,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'Tell us about yourself...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.gray200, width: 2),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.black, width: 2),
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Review Links
              if (privacyAccepted && termsAccepted)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: _showPrivacyPolicy,
                      child: Text(
                        'Review Privacy Policy',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.black,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: _showTermsConditions,
                      child: Text(
                        'Review Terms',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.black,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 32),

              // Submit
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isFormValid && privacyAccepted && termsAccepted ? handleSubmit : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.black,
                    disabledBackgroundColor: AppColors.gray300,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text('Create Profile', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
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
