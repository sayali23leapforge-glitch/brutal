import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class TermsScreen extends StatelessWidget {
  final bool isSignupFlow;
  final VoidCallback? onAccept;
  
  const TermsScreen({
    Key? key,
    this.isSignupFlow = false,
    this.onAccept,
  }) : super(key: key);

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
      body: Stack(
        children: [
          SingleChildScrollView(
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
                  'By downloading, accessing, and using the DreamFlow mobile application ("App"), you agree to be bound by these Terms and Conditions. If you do not agree with any part of these terms, you are prohibited from using or accessing this App.'),
                const SizedBox(height: 20),
                _buildSection(context, '2. Age Requirement (18+)',
                  '⚠️ CRITICAL: DreamFlow is exclusively for users aged 18 years or older. By using this App, you confirm that:\n\n• You are at least 18 years of age\n• You are legally capable of entering into binding agreements\n• Your date of birth information is accurate and truthful\n• You have not been restricted from using dating/social apps\n\nUsers under 18 are strictly prohibited. Violation of this requirement will result in immediate account termination and may result in legal action.'),
                const SizedBox(height: 20),
                _buildSection(context, '3. Service Description',
                  'DreamFlow is a social platform that enables users to:\n\n• Create and manage their profiles with photos and preferences\n• Rate other users on a 1-5 star scale\n• Send and receive follow requests\n• View their ratings and average score\n• Send direct messages to connections\n• Subscribe to premium features for enhanced functionality\n\nAll interactions are voluntary and user-controlled.'),
                const SizedBox(height: 20),
                _buildSection(context, '4. User Responsibilities',
                  'You agree to:\n\n• Provide accurate, current, and complete information\n• Keep your password confidential and secure\n• Not use the app for unlawful purposes\n• Not harass, threaten, or abuse other users\n• Not share sexually explicit or inappropriate content\n• Not impersonate other users\n• Not attempt to hack or compromise app security\n• Not spam or send unsolicited messages\n• Report abusive users and inappropriate content\n\nViolation of these terms may result in suspension or permanent ban.'),
                const SizedBox(height: 20),
                _buildSection(context, '5. Rating System',
                  'The rating system is designed for honest user feedback:\n\n• Ratings are based on the rater\'s personal preference\n• Genuine ratings help users understand their reception\n• You may rate each user only once\n• Ratings cannot be modified after submission\n• Your rating remains private (anonymous)\n• Manipulating or coordinating group ratings is prohibited\n• Rating users solely to harm reputation is prohibited'),
                const SizedBox(height: 20),
                _buildSection(context, '6. Messaging & Connections',
                  '• You can only message users you are connected with\n• Both parties must accept a follow request to connect\n• Messages must be respectful and appropriate\n• Threatening, harassing, or explicit messages are prohibited\n• DreamFlow monitors reports of inappropriate behavior\n• You can block users who make you uncomfortable\n• Users breaching messaging guidelines will be banned'),
                const SizedBox(height: 20),
                _buildSection(context, '7. Photos & Content',
                  '• Photos must be of yourself and current\n• No explicit, obscene, or offensive photos\n• No photos of minors in any context\n• No photos of other people without consent\n• No copyrighted material or inappropriate content\n• DreamFlow reserves the right to remove violating photos\n• Repeated violations result in account termination'),
                const SizedBox(height: 20),
                _buildSection(context, '8. Premium Subscription',
                  '• Premium is optional for enhanced features\n• Subscriptions auto-renew unless cancelled\n• You can cancel anytime from settings\n• Refunds follow app store policies\n• Premium features include unlimited ratings and analytics\n• Subscription prices vary by region'),
                const SizedBox(height: 20),
                _buildSection(context, '9. Account Termination',
                  'DreamFlow reserves the right to suspend or terminate your account if you:\n\n• Violate these terms\n• Use the app unlawfully\n• Harass or threaten other users\n• Create multiple accounts to manipulate the system\n• Share explicit or inappropriate content\n• Attempt to compromise app security\n• Are under 18 years of age\n\nTerminated users are permanently banned.'),
                const SizedBox(height: 20),
                _buildSection(context, '10. Data & Privacy',
                  'Your privacy is protected through:\n\n• Encrypted data transmission\n• Firebase secure authentication\n• Limited data sharing practices\n• Your right to delete your account\n• Anonymous rating system\n• User control over visibility\n\nRefer to our Privacy Policy for complete information.'),
                const SizedBox(height: 20),
                _buildSection(context, '11. Limitation of Liability',
                  'DreamFlow is provided "as is" without warranties. We are not liable for:\n\n• Matches that don\'t work out\n• Personal relationships or conflicts\n• Data loss or unauthorized access\n• Service interruptions or downtime\n• Third-party content or behavior\n• Technical issues or bugs\n\nUsers assume responsibility for their interactions.'),
                const SizedBox(height: 20),
                _buildSection(context, '12. Prohibited Activities',
                  'You will not:\n\n• Use the app for human trafficking or exploitation\n• Facilitate illegal activities\n• Scam or defraud other users\n• Collect data without permission\n• Reverse engineer or modify the app\n• Create automated bots or scripts\n• Sell or transfer your account\n• Use the app under false identity\n• Coordinate group harassment\n• Attempt unauthorized access\n\nViolations may result in criminal prosecution.'),
                const SizedBox(height: 20),
                _buildSection(context, '13. Changes to Terms',
                  'We may update these terms at any time. Changes take effect immediately upon posting. Your continued use means acceptance of new terms. Major changes will be notified through the app.'),
                const SizedBox(height: 20),
                _buildSection(context, '14. Governing Law',
                  'These terms are governed by applicable law in the jurisdiction where DreamFlow operates. You consent to the jurisdiction and venue of courts in that location.'),
                const SizedBox(height: 20),
                _buildSection(context, '15. Contact',
                  'For legal questions or concerns:\n\nEmail: legal@dreamflow.app\nSupport: support@dreamflow.app\n\nWe respond to inquiries within 7 business days.'),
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
                    'Accept & Create Profile',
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
