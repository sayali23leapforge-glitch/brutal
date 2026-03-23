import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  final bool isSignupFlow;
  final VoidCallback? onAccept;
  
  const PrivacyPolicyScreen({
    Key? key,
    this.isSignupFlow = false,
    this.onAccept,
  }) : super(key: key);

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
      body: Stack(
        children: [
          SingleChildScrollView(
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
                _buildSection(context, 'About DreamFlow',
                  'DreamFlow is a social rating and matching platform that allows users to discover, rate, and connect with potential matches based on mutual interests and preferences. Our platform combines real-time messaging, social following, and community engagement features to create meaningful connections.'),
                const SizedBox(height: 20),
                _buildSection(context, 'Age Requirement (18+)',
                  '⚠️ IMPORTANT: DreamFlow is strictly for users aged 18 years and above. By signing up and using this app, you confirm and warrant that you are at least 18 years old. We verify your age based on your date of birth during profile creation. Users who are not 18+ are strictly prohibited from using this service. Any false information regarding age will result in immediate account termination and potential legal action.'),
                const SizedBox(height: 20),
                _buildSection(context, 'Information Collection and Use',
                  'We collect the following information:\n\n• Account Information: Email, phone number, date of birth (for age verification)\n• Profile Information: Username, photos, bio, gender, gender preference\n• Interaction Data: Who you rate, follow requests, messages, connections\n• Ratings Data: Profile ratings (1-5 stars), daily rating count, average rating\n• Premium Data: Subscription status and plan details\n• Device Information: Device type, OS, unique identifiers, IP address\n\nAll information is used to:\n• Provide and maintain the rating and matching experience\n• Verify your age compliance (18+ requirement)\n• Personalize recommendations and matches\n• Enable messaging and social features\n• Improve our service and user experience'),
                const SizedBox(height: 20),
                _buildSection(context, 'How We Use Your Data',
                  'DreamFlow uses your information for:\n\n1. Service Delivery:\n   - Account creation and authentication\n   - Profile display and matching\n   - Rating system and statistics\n   - Messaging and social features\n\n2. Safety & Security:\n   - Age verification (18+ compliance)\n   - Fraud prevention and account security\n   - Blocking inappropriate users\n\n3. Improvement:\n   - Analyzing user behavior and preferences\n   - Developing new features\n   - Optimizing app performance\n\n4. Communication:\n   - Service updates and announcements\n   - Support and customer service\n   - Promotional content (optional)'),
                const SizedBox(height: 20),
                _buildSection(context, 'Data Security',
                  'We implement industry-standard security measures:\n\n• All data is encrypted in transit and at rest\n• Firebase secure authentication protocols\n• Regular security audits and updates\n• Strict access controls for internal staff\n• HTTPS encrypted all communication\n\nHowever, no security system is 100% impenetrable. We cannot guarantee absolute security of your personal information.'),
                const SizedBox(height: 20),
                _buildSection(context, 'Your Rights & Control',
                  'You have full control over your data:\n\n• View: Access all your profile information anytime\n• Edit: Update your photos, bio, preferences\n• Export: Request a copy of your data\n• Right to be Forgotten: Delete your account and all associated data\n• Opt-out: Control communication preferences\n\nTo exercise these rights, contact support@dreamflow.app'),
                const SizedBox(height: 20),
                _buildSection(context, 'Rating & Privacy',
                  'When you rate another user:\n• Your rating is anonymous (they see the rating but not your identity)\n• Your privacy is protected\n• Rating data helps users understand their reception\n• Ratings are used to match compatible users\n\nYou can view who rated you (with Premium) but your information is never shared without consent.'),
                const SizedBox(height: 20),
                _buildSection(context, 'Firebase & Third Parties',
                  'DreamFlow uses Google Firebase for:\n• Secure authentication (phone & email)\n• Real-time database (encrypted)\n• Cloud storage for photos\n\nFirebase processes data according to Google\'s privacy policy. We do NOT share your data with other third parties for marketing or sales.'),
                const SizedBox(height: 20),
                _buildSection(context, 'Data Retention',
                  'We retain your data as long as your account is active. Upon deletion:\n• Profile immediately becomes inaccessible\n• All ratings and messages are anonymized\n• Photos deleted within 30 days\n• Complete data removal possible via request\n\nSome data may be retained for legal compliance.'),
                const SizedBox(height: 20),
                _buildSection(context, 'Changes to This Policy',
                  'We may update this policy periodically. Changes take effect 30 days after posting. Continued use constitutes acceptance of new terms.'),
                SizedBox(height: isSignupFlow ? 100 : 40),
              ],
            ),
          ),
          if (isSignupFlow)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.black.withOpacity(0.1),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: onAccept,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.black,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text(
                    'Accept & Continue',
                    style: TextStyle(
                      color: AppColors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ),
        ],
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
