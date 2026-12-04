import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/user_profile.dart';
import '../services/locale_service.dart';
import '../theme/app_theme.dart';

class SubscriptionScreen extends StatefulWidget {
  final UserProfile? userProfile;
  final ValueChanged<UserProfile>? onProfileUpdated;

  const SubscriptionScreen({
    super.key,
    this.userProfile,
    this.onProfileUpdated,
  });

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  int _selectedPlanIndex = 0; // 0: Basic, 1: Pro, 2: Enterprise
  bool _isProcessing = false;

  List<Map<String, dynamic>> _getPlans(bool isIndonesian) {
    if (isIndonesian) {
      return [
        {
          'title': 'Agentra Starter',
          'isPopular': false,
          'description':
              'Paket awal untuk mencoba fitur cerdas Agentra tanpa biaya.',
          'price': 'Gratis',
          'features': [
            'Unlimited Chat AI (Agentra Smart Core)',
            '3x Generate Gambar AI Studio per hari',
            '5x Agentra Live DeepSearch™ per hari',
            '1x Komposisi Musik AI Symphony',
            'Cloud Storage Vault 1 GB',
          ],
        },
        {
          'title': 'Agentra Pro',
          'isPopular': true,
          'description':
              'Paling diminati! Akses penuh Agentra Neural 4.0, web search cerdas, dan kreasi konten kreatif.',
          'price': 'Rp 49.000/bulan',
          'features': [
            'Unlimited Chat Agentra Neural 4.0 Engine',
            '100x Agentra Live DeepSearch™ Real-Time',
            '80x Gambar HD Agentra Studio Visual',
            '8x Komposisi Musik Penuh Agentra Symphony',
            'Cloud Storage Vault 25 GB',
            'AI Scan Barcode & Voice Assistant tanpa batas',
          ],
        },
        {
          'title': 'Agentra Ultra',
          'isPopular': false,
          'description':
              'Solusi terlengkap untuk kreator konten, desainer, dan bisnis yang butuh performa tanpa batas.',
          'price': 'Rp 139.000/bulan',
          'features': [
            'Akses Prioritas Agentra Quantum Ultra & Vision',
            'Unlimited Agentra Live DeepSearch™',
            '300x Gambar HD Resolusi Tinggi Agentra Studio',
            '30x Komposisi Musik Penuh Agentra Symphony',
            'Cloud Storage Vault 100 GB',
            'Prioritas Akses Server Turbo & Respon Kilat',
          ],
        },
      ];
    } else {
      return [
        {
          'title': 'Agentra Starter',
          'isPopular': false,
          'description':
              'Get started with Agentra core features at zero cost.',
          'price': 'Free',
          'features': [
            'Unlimited AI Chat (Agentra Smart Core)',
            '3x AI Studio Image Generations per day',
            '5x Agentra Live DeepSearch™ per day',
            '1x Symphony Music Trial',
            '1 GB Cloud Storage Vault',
          ],
        },
        {
          'title': 'Agentra Pro',
          'isPopular': true,
          'description':
              'Most Popular! Full access to Agentra Neural 4.0, live deep search, and creative multimedia tools.',
          'price': r'$3.49/month',
          'features': [
            'Unlimited Agentra Neural 4.0 Engine Chat',
            '100x Agentra Live DeepSearch™ Real-Time',
            '80x HD Images via Agentra Studio Visual',
            '8x Full Agentra Symphony Music Tracks',
            '25 GB Cloud Storage Vault',
            'Unlimited AI Barcode Scanner & Voice Assistant',
          ],
        },
        {
          'title': 'Agentra Ultra',
          'isPopular': false,
          'description':
              'Ultimate powerhouse for creators, designers, and power users demanding peak performance.',
          'price': r'$8.99/month',
          'features': [
            'Priority Access to Agentra Quantum Ultra & Vision',
            'Unlimited Agentra Live DeepSearch™',
            '300x Ultra-HD Images via Agentra Studio',
            '30x Full Agentra Symphony Music Tracks',
            '100 GB Cloud Storage Vault',
            'Dedicated Turbo Server Priority & Ultra-Fast Response',
          ],
        },
      ];
    }
  }

  void _handleSelectPlan(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedPlanIndex = index;
    });
  }

  void _handleSubscribe(Map<String, dynamic> plan) async {
    HapticFeedback.heavyImpact();
    setState(() => _isProcessing = true);

    await Future.delayed(const Duration(milliseconds: 1200));

    if (!mounted) return;
    setState(() => _isProcessing = false);

    if (widget.userProfile != null && widget.onProfileUpdated != null) {
      final updated = widget.userProfile!.copyWith(
        isPremium: true,
        subscriptionPlan: plan['title'] as String?,
      );
      widget.onProfileUpdated!(updated);
    }

    final isIndonesian = LocaleService().isIndonesian;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isIndonesian
              ? 'Berhasil berlangganan ${plan['title']}!'
              : 'Successfully subscribed to ${plan['title']}!',
        ),
        backgroundColor: const Color(0xFFE500AC),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return ValueListenableBuilder<String>(
      valueListenable: LocaleService.languageNotifier,
      builder: (context, currentLang, _) {
        final isIndonesian = LocaleService().isIndonesian;
        final plans = _getPlans(isIndonesian);

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
            systemStatusBarContrastEnforced: false,
            systemNavigationBarColor: Colors.white,
            systemNavigationBarDividerColor: Colors.transparent,
            systemNavigationBarIconBrightness: Brightness.dark,
            systemNavigationBarContrastEnforced: true,
          ),
          child: Scaffold(
            backgroundColor: Colors.white,
            body: SafeArea(
              top: false,
              bottom: true,
              child: Container(
                width: double.infinity,
                height: double.infinity,
                color: Colors.white,
                child: Column(
                  children: [
                    SizedBox(height: math.max(topPadding, 16.0) + 10.0),

                    // Top Navigation Bar
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Circular Back Button
                          InkWell(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              Navigator.pop(context);
                            },
                            borderRadius: BorderRadius.circular(19),
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFFF1F5F9),
                                  width: 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.03),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: const Center(
                                child: Icon(
                                  LucideIcons.arrowLeft,
                                  size: 18,
                                  color: AppTheme.textDark,
                                ),
                              ),
                            ),
                          ),

                          // Screen Title
                          Text(
                            LocaleService.tr('sub_title'),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1E293B),
                              letterSpacing: -0.3,
                            ),
                          ),

                          // Circular More Options Button
                          InkWell(
                            onTap: () {
                              HapticFeedback.lightImpact();
                            },
                            borderRadius: BorderRadius.circular(19),
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFFF1F5F9),
                                  width: 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.03),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: const Center(
                                child: Icon(
                                  LucideIcons.moreHorizontal,
                                  size: 20,
                                  color: AppTheme.textDark,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Content Area with Subscription Cards
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        padding: EdgeInsets.only(
                          left: 20,
                          right: 20,
                          top: 10,
                          bottom: math.max(bottomPadding, 16.0) + 20,
                        ),
                        child: Column(
                          children: List.generate(plans.length, (index) {
                            final plan = plans[index];
                            final isSelected = _selectedPlanIndex == index;

                            return _buildPlanCard(
                              plan: plan,
                              index: index,
                              isSelected: isSelected,
                              isIndonesian: isIndonesian,
                            )
                                .animate()
                                .fadeIn(
                                  delay: Duration(milliseconds: 100 * index),
                                  duration: 350.ms,
                                )
                                .slideY(
                                  begin: 0.08,
                                  end: 0,
                                  duration: 350.ms,
                                  curve: Curves.easeOutQuad,
                                );
                          }),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPlanCard({
    required Map<String, dynamic> plan,
    required int index,
    required bool isSelected,
    required bool isIndonesian,
  }) {
    final isPopular = plan['isPopular'] == true;
    final List<String> features = List<String>.from(plan['features'] ?? []);

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isSelected ? const Color(0xFFFCE7F3) : const Color(0xFFF1F5F9),
          width: isSelected ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isSelected ? 0.04 : 0.02),
            blurRadius: isSelected ? 16 : 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: () => _handleSelectPlan(index),
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Header Row: Plan Title & Popular Badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      plan['title'],
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                        letterSpacing: -0.3,
                      ),
                    ),
                    if (isPopular)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF7ED),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFFFEDD5),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          isIndonesian ? 'Populer' : 'Popular',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFF59E0B),
                          ),
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 8),

                // Plan Description
                Text(
                  plan['description'],
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w400,
                  ),
                ),

                const SizedBox(height: 14),

                // Price Tag
                Text(
                  plan['price'],
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFE500AC),
                    letterSpacing: -0.4,
                  ),
                ),

                // Features & Get Started button (Shown when selected)
                if (isSelected) ...[
                  const SizedBox(height: 18),

                  // Feature List
                  ...features.map((feature) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 20,
                            height: 20,
                            decoration: const BoxDecoration(
                              color: Color(0xFF3B82F6),
                              shape: BoxShape.circle,
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.check,
                                color: Colors.white,
                                size: 13,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              feature,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),

                  const SizedBox(height: 10),

                  // "Get Started" Action Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isProcessing ? null : () => _handleSubscribe(plan),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE500AC),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      child: _isProcessing
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              LocaleService.tr('sub_get_started'),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                              ),
                            ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
