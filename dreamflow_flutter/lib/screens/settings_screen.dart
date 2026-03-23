import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../controllers/app_controller.dart';
import '../theme/app_theme.dart';
import 'followers_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final controller = Get.find<AppController>();
  bool showPreferencesModal = false;
  bool showFollowersModal = false;
  bool showFollowersList = true; // true = followers, false = following
  int currentPhotoIndex = 0;
  final ImagePicker _imagePicker = ImagePicker();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final user = controller.user.value;
      if (user == null) return const SizedBox();

      return SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: MediaQuery.of(context).padding.top + 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Settings', style: Theme.of(context).textTheme.displaySmall),
                    _buildNotificationIcon(),
                  ],
                ),
                const SizedBox(height: 8),
                Text('Manage your account',
                    style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                          color: AppColors.gray500,
                        )),
                const SizedBox(height: 24),

                // Profile Summary with Photos
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.gray50,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // User Info
                      Row(
                        children: [
                          // First photo or placeholder
                          GestureDetector(
                            onTap: user.photos.isNotEmpty ? () => _showPhotoGallery() : null,
                            child: Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: AppColors.gray300,
                                shape: BoxShape.circle,
                                image: user.photos.isNotEmpty
                                    ? DecorationImage(
                                        image: _getImageProvider(user.photos.first),
                                        fit: BoxFit.cover,
                                      )
                                    : null,
                              ),
                              child: user.photos.isEmpty
                                  ? const Icon(Icons.person, color: AppColors.gray500)
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(user.username,
                                  style: Theme.of(context).textTheme.titleLarge),
                              Text('${user.age} years old',
                                  style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                                        color: AppColors.gray600,
                                      )),
                              if (user.isPremium)
                                Container(
                                  margin: const EdgeInsets.only(top: 4),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.black,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Text('Premium',
                                      style: TextStyle(
                                        color: AppColors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                      )),
                                ),
                            ],
                          ),
                        ],
                      ),
                      
                      // Photo Count
                      if (user.photos.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.black,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${user.photos.length} photo${user.photos.length != 1 ? 's' : ''}',
                            style: const TextStyle(
                              color: AppColors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Photo thumbnails
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: List.generate(
                              user.photos.length,
                              (index) => Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: GestureDetector(
                                  onTap: () => _showPhotoGallery(initialIndex: index),
                                  child: Container(
                                    width: 50,
                                    height: 50,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: currentPhotoIndex == index
                                            ? AppColors.black
                                            : AppColors.gray300,
                                        width: 2,
                                      ),
                                      image: DecorationImage(
                                        image: _getImageProvider(user.photos[index]),
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Settings Options
                _buildSettingItem('Edit Profile', Icons.person_outline, () => _showEditProfileModal()),
                const SizedBox(height: 8),
                _buildSettingItem('Change Photos', Icons.image_outlined, () => _showChangePhotosModal()),
                const SizedBox(height: 8),
                _buildSettingItem('Report an Issue', Icons.flag_outlined, () => _showReportIssueModal()),
                const SizedBox(height: 8),
                _buildSettingItem('Preferences', Icons.tune_outlined, () => _showPreferencesModal()),
                const SizedBox(height: 8),
                _buildSettingItemWithCount('Followers', Icons.people_outline, user.followers.length, () => _showFollowersModal(true)),
                const SizedBox(height: 8),
                _buildSettingItemWithCount('Following', Icons.people_outline, user.following.length, () => _showFollowersModal(false)),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () => _showPremiumPlans(),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.amber[700]!, Colors.amber[500]!],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: AppColors.white,
                                borderRadius: BorderRadius.all(Radius.circular(8)),
                              ),
                              child: const Icon(Icons.star, size: 18, color: Colors.amber),
                            ),
                            const SizedBox(width: 12),
                            Text('Premium Plans',
                                style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                                      color: AppColors.white,
                                      fontWeight: FontWeight.w600,
                                    )),
                          ],
                        ),
                        const Icon(Icons.chevron_right, color: AppColors.white, size: 20),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () => _showDeleteModal(),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.red50,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: AppColors.white,
                                borderRadius: BorderRadius.all(Radius.circular(8)),
                              ),
                              child: const Icon(Icons.delete_outline, size: 18, color: AppColors.red),
                            ),
                            const SizedBox(width: 12),
                            Text('Delete Profile',
                                style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                                      color: AppColors.red,
                                      fontWeight: FontWeight.w600,
                                    )),
                          ],
                        ),
                        const Icon(Icons.chevron_right, color: AppColors.red, size: 20),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () {
                    controller.logout();
                  },
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.gray50,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: AppColors.white,
                                borderRadius: BorderRadius.all(Radius.circular(8)),
                              ),
                              child: const Icon(Icons.logout, size: 18),
                            ),
                            const SizedBox(width: 12),
                            Text('Log Out',
                                style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                                      fontWeight: FontWeight.w600,
                                    )),
                          ],
                        ),
                        const Icon(Icons.chevron_right, color: AppColors.gray400, size: 20),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                // Legal Links
                Text('Legal', style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                )),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () => _navigateToScreen('terms'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Terms and Conditions',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Colors.blue,
                                )),
                        const Icon(Icons.chevron_right, color: AppColors.gray400, size: 20),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () => _navigateToScreen('privacy'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Privacy Policy',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Colors.blue,
                                )),
                        const Icon(Icons.chevron_right, color: AppColors.gray400, size: 20),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      );
    });
  }

  Widget _buildSettingItem(String label, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.gray50,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.all(Radius.circular(8)),
                  ),
                  child: Icon(icon, size: 18),
                ),
                const SizedBox(width: 12),
                Text(label,
                    style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                          fontWeight: FontWeight.w600,
                        )),
              ],
            ),
            const Icon(Icons.chevron_right, color: AppColors.gray400, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingItemWithCount(String label, IconData icon, int count, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.gray50,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.all(Radius.circular(8)),
                  ),
                  child: Icon(icon, size: 18),
                ),
                const SizedBox(width: 12),
                Text(label,
                    style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                          fontWeight: FontWeight.w600,
                        )),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.black,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    count.toString(),
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const Icon(Icons.chevron_right, color: AppColors.gray400, size: 20),
          ],
        ),
      ),
    );
  }

  void _showDeleteModal() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: AppColors.white,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.red50,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.warning_outlined, size: 32, color: AppColors.red),
            ),
            const SizedBox(height: 16),
            Text('Delete Profile?',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text(
              'This action cannot be undone',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.gray600),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      // Close the dialog
                      Navigator.pop(context);
                      // Delete the profile - this changes screen to 'createProfile'
                      // The RootScreen in main.dart will handle the navigation
                      await controller.deleteUserProfile();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.red,
                    ),
                    child: const Text('Delete'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showEditProfileModal() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: AppColors.white,
        title: Text('Edit Profile', style: Theme.of(context).textTheme.titleLarge),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: InputDecoration(
                labelText: 'Username',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Bio',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showReportIssueModal() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: AppColors.white,
        title: Text('Report an Issue', style: Theme.of(context).textTheme.titleLarge),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: InputDecoration(
                labelText: 'Issue Title',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              maxLines: 4,
              decoration: InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  void _showPreferencesModal() {
    final user = controller.user.value;
    if (user == null) return;

    String selectedPreference = user.genderPreference ?? 'everyone';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: AppColors.white,
          title: Text('Preferences', style: Theme.of(context).textTheme.titleLarge),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Show profiles of', style: Theme.of(context).textTheme.bodyLarge),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.gray300),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: DropdownButton<String>(
                    value: selectedPreference,
                    isExpanded: true,
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(value: 'everyone', child: Text('Everyone')),
                      DropdownMenuItem(value: 'male', child: Text('Men')),
                      DropdownMenuItem(value: 'female', child: Text('Women')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => selectedPreference = value);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                // Save preference to Firebase
                await controller.updateUserPreference(selectedPreference);
                if (mounted) Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showFollowersModal(bool isFollowers) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: AppColors.white,
        title: Text(
          isFollowers ? 'Followers' : 'Following',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: FollowersScreen(
            type: isFollowers ? 'followers' : 'following',
            onClose: () => Navigator.pop(context),
          ),
        ),
      ),
    );
  }

  void _showPhotoGallery({int initialIndex = 0}) {
    int photoIndex = initialIndex;
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          final user = controller.user.value;
          if (user == null || user.photos.isEmpty) return const SizedBox();

          return Dialog(
            backgroundColor: AppColors.black,
            insetPadding: const EdgeInsets.all(0),
            child: Stack(
              children: [
                // Photo viewer
                PageView.builder(
                  onPageChanged: (index) => setState(() => photoIndex = index),
                  itemCount: user.photos.length,
                  itemBuilder: (context, index) => Container(
                    color: AppColors.black,
                    child: Image(
                      image: _getImageProvider(user.photos[index]),
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                
                // Close button
                Positioned(
                  top: 16,
                  right: 16,
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      padding: const EdgeInsets.all(8),
                      child: const Icon(Icons.close, color: AppColors.white, size: 24),
                    ),
                  ),
                ),
                
                // Photo counter
                Positioned(
                  bottom: 16,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '${photoIndex + 1}/${user.photos.length}',
                        style: const TextStyle(
                          color: AppColors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Get image provider for both file paths and URLs
  ImageProvider _getImageProvider(String photoPath) {
    if (photoPath.startsWith('http')) {
      // It's a URL from Firebase Storage
      return NetworkImage(photoPath);
    } else {
      // It's a local file path
      return FileImage(File(photoPath));
    }
  }

  Future<void> _pickPhotos() async {
    try {
      final user = controller.user.value;
      if (user == null) return;

      final List<XFile> pickedFiles = await _imagePicker.pickMultiImage(
        imageQuality: 85,
        limit: 9,
      );
      
      if (pickedFiles.isNotEmpty) {
        // Show loading
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(
            child: CircularProgressIndicator(),
          ),
        );

        // Convert to File objects
        final files = pickedFiles.map((file) => File(file.path)).toList();
        
        // Upload photos to Firebase Storage
        final photoUrls = await controller.uploadPhotos(files);
        
        Navigator.pop(context); // Close loading dialog

        if (photoUrls.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to upload photos')),
          );
          return;
        }
        
        // Update user with new photo URLs
        final updatedUser = user.copyWith(photos: photoUrls);
        
        // Save to Firebase
        final saved = await controller.saveUserProfile(updatedUser);
        if (!saved) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                controller.errorMessage.value.isNotEmpty
                    ? controller.errorMessage.value
                    : 'Failed to update profile photos',
              ),
            ),
          );
          return;
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photos updated successfully')),
        );
      }
    } catch (e) {
      print('Error picking photos: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  void _showChangePhotosModal() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: AppColors.white,
        title: Text('Change Photos', style: Theme.of(context).textTheme.titleLarge),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.image_outlined, size: 48, color: AppColors.gray400),
            const SizedBox(height: 16),
            const Text(
              'Select new photos for your profile. You can choose up to 9 photos.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.gray600),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              _pickPhotos();
              Navigator.pop(context);
            },
            child: const Text('Select Photos'),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationIcon() {
    final hasNotifications = controller.followRequests.isNotEmpty;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              controller.showNotificationModal(context);
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.gray100,
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(8),
              child: const Icon(Icons.notifications, size: 24),
            ),
          ),
        ),
        if (hasNotifications)
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
              constraints: const BoxConstraints(
                minWidth: 18,
                minHeight: 18,
              ),
              child: Center(
                child: Text(
                  controller.followRequests.length.toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  void _showPremiumPlans() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        backgroundColor: AppColors.white,
        title: Text(
          'Premium Plans',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildPlanCard(
                context,
                'Free',
                '₹0/month',
                ['15 ratings per day', 'See only total ratings on score page', 'Basic profile'],
                isSelected: !(controller.user.value?.isPremium ?? false),
                actionLabel: 'Current Plan',
                onAction: () async {
                  final success = await controller.updateSubscriptionPlan(isPremium: false);
                  if (!mounted) return;
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(success ? 'Free plan active (15 ratings/day)' : controller.errorMessage.value),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              _buildPlanCard(
                context,
                'Premium',
                '₹299/month',
                ['Unlimited ratings', 'View who rated you', 'Advanced profile', 'Priority support'],
                isSelected: controller.user.value?.isPremium ?? false,
                actionLabel: 'Choose ₹299',
                onAction: () async {
                  final success = await controller.updateSubscriptionPlan(isPremium: true);
                  if (!mounted) return;
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(success ? 'Premium ₹299 activated' : controller.errorMessage.value),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanCard(
    BuildContext context,
    String name,
    String price,
    List<String> features, {
    bool isSelected = false,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: isSelected ? Border.all(color: Colors.amber, width: 2) : Border.all(color: AppColors.gray200),
        borderRadius: BorderRadius.circular(12),
        color: isSelected ? Colors.amber.withOpacity(0.05) : AppColors.gray50,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(name, style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              )),
              if (isSelected)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.amber,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text('Active', style: TextStyle(color: AppColors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(price, style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.amber : null,
          )),
          const SizedBox(height: 12),
          ...features.map((feature) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                const Icon(Icons.check, size: 16, color: Colors.green),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    feature,
                    style: Theme.of(context).textTheme.bodySmall,
                    softWrap: true,
                  ),
                ),
              ],
            ),
          )),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onAction,
              child: Text(actionLabel),
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToScreen(String type) {
    if (type == 'terms') {
      Get.to(() => const _TermsScreen());
    } else if (type == 'privacy') {
      Get.to(() => const _PrivacyPolicyScreen());
    }
  }
}

class _TermsScreen extends StatelessWidget {
  const _TermsScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Terms and Conditions'),
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              iconSize: 28,
              icon: const Icon(Icons.close, color: Colors.black),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Terms and Conditions',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Last Updated: February 2026',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.gray500,
              ),
            ),
            const SizedBox(height: 30),
            _buildSection(context, '1. Acceptance of Terms',
              'By accessing and using the DreamFlow app, you accept and agree to be bound by the terms and provision of this agreement.'),
            const SizedBox(height: 20),
            _buildSection(context, '2. Use License',
              'Permission is granted to temporarily download one copy of the materials for personal, non-commercial use only.'),
            const SizedBox(height: 20),
            _buildSection(context, '3. User Conduct',
              'Users agree to use the app only for lawful purposes and in a way that does not infringe upon the rights of others.'),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(BuildContext context, String title, String content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          content,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.gray500,
            height: 1.6,
          ),
        ),
      ],
    );
  }
}

class _PrivacyPolicyScreen extends StatelessWidget {
  const _PrivacyPolicyScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy Policy'),
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              iconSize: 28,
              icon: const Icon(Icons.close, color: Colors.black),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Privacy Policy',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Last Updated: February 2026',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.gray500,
              ),
            ),
            const SizedBox(height: 30),
            _buildSection(context, 'Introduction',
              'DreamFlow operates the DreamFlow mobile application. This page informs you of our policies regarding the collection, use, and disclosure of personal data.'),
            const SizedBox(height: 20),
            _buildSection(context, 'Information Collection',
              'We collect account information, profile information, usage data, and device information to provide and improve our Service.'),
            const SizedBox(height: 20),
            _buildSection(context, 'Data Security',
              'The security of your data is important to us. We strive to use commercially acceptable means to protect your Personal Data.'),
            const SizedBox(height: 20),
            _buildSection(context, 'Your Rights',
              'You have the right to access, rectify, erase, and port your personal data. Please contact us to exercise these rights.'),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(BuildContext context, String title, String content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          content,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.gray500,
            height: 1.6,
          ),
        ),
      ],
    );
  }
}
