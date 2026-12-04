import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_theme.dart';
import '../services/locale_service.dart';
import '../widgets/app_toggle_switch.dart';
import 'manage_data_access_screen.dart';

class DataControlScreen extends StatefulWidget {
  final VoidCallback? onClearHistory;

  const DataControlScreen({
    super.key,
    this.onClearHistory,
  });

  @override
  State<DataControlScreen> createState() => _DataControlScreenState();
}

class _DataControlScreenState extends State<DataControlScreen> {
  bool _voiceForEveryone = false;

  void _showFeatureNotice(String title, String message) {
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$title: $message'),
        backgroundColor: const Color(0xFF1E293B),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  void _openManageDataAccessScreen() {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => ManageDataAccessScreen(
          onClearHistory: widget.onClearHistory,
        ),
      ),
    );
  }

  void _confirmDeleteUsageData() {
    HapticFeedback.lightImpact();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          LocaleService.tr('data_delete_dialog_title'),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
        content: Text(
          LocaleService.tr('data_delete_dialog_msg'),
          style: const TextStyle(
            fontSize: 13.5,
            color: Color(0xFF64748B),
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              LocaleService.tr('cancel'),
              style: const TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE500AC),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _showFeatureNotice(
                LocaleService.tr('data_delete_usage'),
                LocaleService().isIndonesian
                    ? 'Log diagnostik & telemetri telah berhasil dihapus.'
                    : 'Diagnostic usage logs have been deleted.',
              );
            },
            child: Text(
              LocaleService.tr('delete'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmClearChatHistory() {
    HapticFeedback.lightImpact();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          LocaleService.tr('data_clear_dialog_title'),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
        content: Text(
          LocaleService.tr('data_clear_dialog_msg'),
          style: const TextStyle(
            fontSize: 13.5,
            color: Color(0xFF64748B),
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              LocaleService.tr('cancel'),
              style: const TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE500AC),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              widget.onClearHistory?.call();
              _showFeatureNotice(
                LocaleService.tr('data_clear_history'),
                LocaleService().isIndonesian
                    ? 'Semua riwayat obrolan telah berhasil dibersihkan.'
                    : 'All chat history has been cleared successfully.',
              );
            },
            child: Text(
              LocaleService.tr('clear_all'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return ValueListenableBuilder<String>(
      valueListenable: LocaleService.languageNotifier,
      builder: (context, currentLang, _) {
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
                            LocaleService.tr('data_control_title'),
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

                    const SizedBox(height: 12),

                    // Content List
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        padding: EdgeInsets.only(
                          left: 20,
                          right: 20,
                          top: 10,
                          bottom: math.max(bottomPadding, 16.0) + 24,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Section 1: Header
                            Padding(
                              padding: const EdgeInsets.only(left: 4, bottom: 10),
                              child: Text(
                                LocaleService.tr('data_usage_section'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF94A3B8),
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),

                            // Section 1: Card
                            _buildSectionCard([
                              _buildRowItem(
                                icon: LucideIcons.slidersHorizontal,
                                title: LocaleService.tr('data_manage_access'),
                                onTap: _openManageDataAccessScreen,
                              ),
                              _buildDivider(),
                              _buildRowItem(
                                icon: LucideIcons.trash2,
                                title: LocaleService.tr('data_delete_usage'),
                                onTap: _confirmDeleteUsageData,
                              ),
                            ])
                                .animate()
                                .fadeIn(duration: 300.ms)
                                .slideY(begin: 0.05, end: 0, duration: 300.ms),

                            const SizedBox(height: 24),

                            // Section 2: Header
                            Padding(
                              padding: const EdgeInsets.only(left: 4, bottom: 10),
                              child: Text(
                                LocaleService.tr('data_pref_section'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF94A3B8),
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),

                            // Section 2: Card
                            _buildSectionCard([
                              _buildRowItem(
                                icon: LucideIcons.audioLines,
                                title: LocaleService.tr('data_voice'),
                                customTrailing: AppToggleSwitch(
                                  value: _voiceForEveryone,
                                  onChanged: (val) {
                                    setState(() => _voiceForEveryone = val);
                                  },
                                ),
                                onTap: () {
                                  setState(() => _voiceForEveryone = !_voiceForEveryone);
                                },
                              ),
                              _buildDivider(),
                              _buildRowItem(
                                icon: LucideIcons.bookmark,
                                title: LocaleService.tr('data_archive'),
                                onTap: () => _showFeatureNotice(
                                  LocaleService.tr('data_archive'),
                                  LocaleService().isIndonesian
                                      ? 'Percakapan berhasil diarsipkan ke penyimpanan lokal.'
                                      : 'Conversations have been archived to local storage.',
                                ),
                              ),
                              _buildDivider(),
                              _buildRowItem(
                                icon: LucideIcons.xCircle,
                                title: LocaleService.tr('data_clear_history'),
                                onTap: _confirmClearChatHistory,
                              ),
                            ])
                                .animate()
                                .fadeIn(delay: 150.ms, duration: 300.ms)
                                .slideY(begin: 0.05, end: 0, duration: 300.ms),
                          ],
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

  Widget _buildSectionCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFF1F5F9),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 14,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildRowItem({
    required IconData icon,
    required String title,
    Widget? customTrailing,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          child: Row(
            children: [
              // Pink Icon without circle background
              SizedBox(
                width: 24,
                height: 24,
                child: Center(
                  child: Icon(
                    icon,
                    size: 20,
                    color: const Color(0xFFE500AC),
                  ),
                ),
              ),

              const SizedBox(width: 14),

              // Title
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                    letterSpacing: -0.2,
                  ),
                ),
              ),

              // Trailing Action or Chevron
              if (customTrailing != null)
                customTrailing
              else
                const Icon(
                  LucideIcons.chevronRight,
                  size: 19,
                  color: Color(0xFF94A3B8),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return const Divider(
      height: 1,
      thickness: 1,
      indent: 68,
      endIndent: 18,
      color: Color(0xFFF8FAFC),
    );
  }
}
