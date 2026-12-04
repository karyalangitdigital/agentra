import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/user_profile.dart';
import '../services/in_app_notification_service.dart';
import '../services/storage_service.dart';
import '../services/locale_service.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_icons.dart';
import 'chat_screen.dart';

class AutomationGalleryScreen extends StatefulWidget {
  final UserProfile userProfile;

  const AutomationGalleryScreen({
    super.key,
    required this.userProfile,
  });

  @override
  State<AutomationGalleryScreen> createState() =>
      _AutomationGalleryScreenState();
}

class _AutomationGalleryScreenState extends State<AutomationGalleryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'Semua';
  String _searchQuery = '';
  Set<String> _favoriteIds = {};
  List<Map<String, dynamic>> _customAutomations = [];
  bool _isLoading = true;

  List<String> get _categories => LocaleService().isIndonesian
      ? [
          'Semua',
          'Favorit',
          'Ide & Kreatif',
          'Coding & Tech',
          'Bisnis & Karir',
          'Marketing & Konten',
          'Edukasi & Belajar',
          'Bahasa & Penulisan',
          'Kustom Saya',
        ]
      : [
          'All',
          'Favorites',
          'Idea & Creative',
          'Coding & Tech',
          'Business & Career',
          'Marketing & Content',
          'Education & Study',
          'Language & Writing',
          'My Custom',
        ];

  @override
  void initState() {
    super.initState();
    _selectedCategory = LocaleService().isIndonesian ? 'Semua' : 'All';
    _loadData();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get _userKey => StorageService.getUserStorageKey(widget.userProfile);

  Future<void> _loadData() async {
    final favs = await StorageService().getFavoriteAutomations(_userKey);
    final customs = await StorageService().getCustomAutomations(_userKey);
    if (mounted) {
      setState(() {
        _favoriteIds = favs;
        _customAutomations = customs;
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleFavorite(String id) async {
    HapticFeedback.lightImpact();
    setState(() {
      if (_favoriteIds.contains(id)) {
        _favoriteIds.remove(id);
      } else {
        _favoriteIds.add(id);
      }
    });
    await StorageService().saveFavoriteAutomations(_userKey, _favoriteIds);
  }

  void _openChatWithPrompt(String prompt) {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => ChatScreen(
          userProfile: widget.userProfile,
          initialPrompt: prompt,
        ),
      ),
    );
  }

  List<Map<String, dynamic>> get _allAutomations {
    return [..._customAutomations, ...LocaleService.getAutomationCards()];
  }

  List<Map<String, dynamic>> get _filteredAutomations {
    return _allAutomations.where((item) {
      final id = item['id']?.toString() ?? '';
      final isCustom = item['isCustom'] == true;
      final category = item['category']?.toString() ?? '';
      final title = item['title']?.toString().toLowerCase() ?? '';
      final subtitle = item['subtitle']?.toString().toLowerCase() ?? '';
      final prompt = item['prompt']?.toString().toLowerCase() ?? '';
      final tags = (item['tags'] as List<dynamic>?)
              ?.map((t) => t.toString().toLowerCase())
              .toList() ??
          [];

      final isAll =
          _selectedCategory == 'Semua' || _selectedCategory == 'All';
      final isFav = _selectedCategory == 'Favorit' ||
          _selectedCategory == 'Favorites';
      final isCustomCat = _selectedCategory == 'Kustom Saya' ||
          _selectedCategory == 'My Custom';

      // Category filter
      if (isFav) {
        if (!_favoriteIds.contains(id)) return false;
      } else if (isCustomCat) {
        if (!isCustom) return false;
      } else if (!isAll) {
        if (category != _selectedCategory) return false;
      }

      // Search query filter
      if (_searchQuery.isNotEmpty) {
        final matchesTitle = title.contains(_searchQuery);
        final matchesSubtitle = subtitle.contains(_searchQuery);
        final matchesPrompt = prompt.contains(_searchQuery);
        final matchesTags = tags.any((tag) => tag.contains(_searchQuery));
        if (!matchesTitle && !matchesSubtitle && !matchesPrompt && !matchesTags) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final filtered = _filteredAutomations;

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
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFFFFF2FA),
                      Color(0xFFFFFBF8),
                      Colors.white,
                    ],
                    stops: [0.0, 0.18, 0.40],
                  ),
                ),
                child: Column(
                  children: [
                    // Top insets spacing
                    SizedBox(height: math.max(topPadding, 16.0) + 8.0),

                    // Navigation Header
                    _buildHeader(),

                    const SizedBox(height: 14),

                    // Search Bar
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: _buildSearchBar(),
                    ),

                    const SizedBox(height: 12),

                    // Category Chips
                    _buildCategoryChips(),

                    const SizedBox(height: 8),

                    // Main Content (Grid / Empty State)
                    Expanded(
                      child: _isLoading
                          ? const Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Color(0xFFE500AC),
                              ),
                            )
                          : filtered.isEmpty
                              ? _buildEmptyState()
                              : _buildGridList(filtered),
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

  // Header with back button, title, and create button
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.pop(context),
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
                  LucideIcons.chevronLeft,
                  size: 20,
                  color: AppTheme.textDark,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  LocaleService.tr('automation_title'),
                  style: const TextStyle(
                    fontSize: 18.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  '${_allAutomations.length} ${LocaleService.tr('automation_subtitle')}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          ),
          // '+ Tambah' Custom Automation Button (Circular)
          InkWell(
            onTap: _showCreateAutomationSheet,
            borderRadius: BorderRadius.circular(19),
            child: Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFE500AC), Color(0xFFC70094)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: PlusCustomIcon(
                  size: 20,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Modern Search Bar
  Widget _buildSearchBar() {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(
            LucideIcons.search,
            size: 17,
            color: Color(0xFF94A3B8),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchController,
              textAlignVertical: TextAlignVertical.center,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: Color(0xFF1E293B),
                height: 1.2,
              ),
              decoration: InputDecoration(
                hintText: LocaleService.tr('automation_search_hint'),
                hintStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF94A3B8),
                  height: 1.2,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          if (_searchQuery.isNotEmpty)
            InkWell(
              onTap: () {
                _searchController.clear();
              },
              borderRadius: BorderRadius.circular(12),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(
                  LucideIcons.x,
                  size: 16,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // Horizontal category filter chips
  Widget _buildCategoryChips() {
    final cats = _categories;
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        physics: const ClampingScrollPhysics(),
        itemCount: cats.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = cats[index];
          final isSelected = _selectedCategory == category;

          return InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                _selectedCategory = category;
              });
            },
            borderRadius: BorderRadius.circular(19),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFFE500AC)
                    : Colors.white,
                borderRadius: BorderRadius.circular(19),
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFFE500AC)
                      : const Color(0xFFCBD5E1),
                  width: 1.2,
                ),
              ),
              child: Center(
                child: Text(
                  category,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.white : const Color(0xFF1E293B),
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // 2-Column Responsive Grid List
  Widget _buildGridList(List<Map<String, dynamic>> items) {
    return GridView.builder(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 154,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return _buildGalleryCard(item);
      },
    );
  }

  // Single Automation Card
  Widget _buildGalleryCard(Map<String, dynamic> item) {
    final id = item['id']?.toString() ?? '';
    final isFavorite = _favoriteIds.contains(id);
    final title = item['title']?.toString() ?? '';
    final subtitle = item['subtitle']?.toString() ?? '';
    final prompt = item['prompt']?.toString() ?? '';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFF1F5F9),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 10,
            spreadRadius: 0,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _showPromptPreviewSheet(item),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top Row: Pink Quote Icon + Star Favorite
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Pink Quote Icon
                        SvgPicture.string(
                          '''<svg width="15" height="15" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
<path d="M6.94664 18.1774C6.94624 18.1776 6.94586 18.1778 6.62567 17.5021L6.94664 18.1774C6.71429 18.2875 6.44096 18.2713 6.22368 18.1338C6.0064 17.9963 5.87469 17.7571 5.87469 17.5V14.9428C3.67613 14.5844 1.99805 12.6765 1.99805 10.3766C1.99805 7.82142 4.06947 5.75 6.62469 5.75C9.17992 5.75 11.2513 7.82142 11.2513 10.3766C11.2513 13.222 10.202 15.1727 9.13017 16.4114C8.59826 17.0262 8.06521 17.461 7.66099 17.7445C7.45857 17.8864 7.28741 17.9911 7.16329 18.062C7.1012 18.0974 7.05074 18.1245 7.01389 18.1437C6.99546 18.1532 6.98041 18.1608 6.969 18.1665L6.95462 18.1735L6.94953 18.176L6.94664 18.1774Z" fill="#E500AC"/>
<path d="M17.6966 18.1774C17.6962 18.1776 17.6959 18.1778 17.3747 17.5L17.6966 18.1774C17.4643 18.2875 17.191 18.2713 16.9737 18.1338C16.7564 17.9963 16.6247 17.7571 16.6247 17.5V14.9428C14.4261 14.5844 12.748 12.6765 12.748 10.3766C12.748 7.82142 14.8195 5.75 17.3747 5.75C19.9299 5.75 22.0013 7.82142 22.0013 10.3766C22.0013 13.222 20.952 15.1727 19.8802 16.4114C19.3483 17.0262 18.8152 17.461 18.411 17.7445C18.2086 17.8864 18.0374 17.9911 17.9133 18.062C17.8512 18.0974 17.8007 18.1245 17.7639 18.1437C17.7455 18.1532 17.7304 18.1608 17.719 18.1665L17.7046 18.1735L17.6995 18.176L17.6966 18.1774Z" fill="#E500AC"/>
</svg>''',
                          width: 15,
                          height: 15,
                        ),

                        // Star Favorite Button
                        InkWell(
                          onTap: () => _toggleFavorite(id),
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: Icon(
                              isFavorite
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              size: 19,
                              color: isFavorite
                                  ? const Color(0xFFF59E0B)
                                  : const Color(0xFFCBD5E1),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Title
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 3),

                    // Subtitle / Question
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        color: Color(0xFF64748B),
                        height: 1.25,
                      ),
                    ),
                  ],
                ),

                // Bottom: Generate Button
                Container(
                  width: double.infinity,
                  height: 30,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE500AC), Color(0xFFC70094)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(15),
                      onTap: () => _openChatWithPrompt(prompt),
                      child: Center(
                        child: Text(
                          LocaleService.tr('generate_btn'),
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Empty State when filter or search has 0 results
  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: const Color(0xFFE500AC).withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(
                  LucideIcons.searchX,
                  size: 24,
                  color: Color(0xFFE500AC),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              LocaleService.tr('automation_empty_title'),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              LocaleService.tr('automation_empty_sub'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.5,
                color: Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: () {
                _searchController.clear();
                setState(() {
                  _selectedCategory =
                      LocaleService().isIndonesian ? 'Semua' : 'All';
                });
              },
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  LocaleService.tr('automation_reset'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Preview & Custom Param Bottom Sheet
  void _showPromptPreviewSheet(Map<String, dynamic> item) {
    HapticFeedback.lightImpact();
    final title = item['title']?.toString() ?? '';
    final prompt = item['prompt']?.toString() ?? '';
    final category = item['category']?.toString() ?? '';
    final isCustom = item['isCustom'] == true;
    final id = item['id']?.toString() ?? '';

    final promptEditController = TextEditingController(text: prompt);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
        final bottomPadding = MediaQuery.of(ctx).padding.bottom;

        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.88,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            bottom: true,
            child: Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: math.max(bottomInset, bottomPadding) + 12,
              ),
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Handle Bar
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Title & Category Badge
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFFE500AC).withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            category,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFE500AC),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Prompt Text Box
                    Text(
                      LocaleService().isIndonesian
                          ? 'Prompt Template (Dapat disesuaikan):'
                          : 'Prompt Template (Editable):',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAFAFA),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFFE2E8F0),
                          width: 1,
                        ),
                      ),
                      child: TextField(
                        controller: promptEditController,
                        maxLines: 4,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF1E293B),
                          height: 1.35,
                        ),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Action Buttons
                    Row(
                      children: [
                        // Copy Button
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              side: const BorderSide(
                                color: Color(0xFFE2E8F0),
                                width: 1,
                              ),
                            ),
                            onPressed: () {
                              Clipboard.setData(
                                  ClipboardData(text: promptEditController.text));
                              Navigator.pop(ctx);
                              InAppNotificationService.show(
                                title: LocaleService().isIndonesian
                                    ? 'Berhasil Disalin'
                                    : 'Copied',
                                message: LocaleService().isIndonesian
                                    ? 'Prompt berhasil disalin ke papan klip'
                                    : 'Prompt copied to clipboard',
                                type: NotificationType.success,
                              );
                            },
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const CopyCustomIcon(
                                    size: 15, color: Color(0xFF475569)),
                                const SizedBox(width: 6),
                                Text(
                                  LocaleService().isIndonesian ? 'Salin' : 'Copy',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF475569),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),

                        // Generate Button
                        Expanded(
                          flex: 2,
                          child: Container(
                            height: 46,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFE500AC), Color(0xFFC70094)],
                              ),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFE500AC)
                                      .withValues(alpha: 0.25),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () {
                                  final finalPrompt =
                                      promptEditController.text.trim();
                                  Navigator.pop(ctx);
                                  if (finalPrompt.isNotEmpty) {
                                    _openChatWithPrompt(finalPrompt);
                                  }
                                },
                                child: Center(
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(LucideIcons.sparkles,
                                          size: 16, color: Colors.white),
                                      const SizedBox(width: 6),
                                      Text(
                                        LocaleService().isIndonesian
                                            ? 'Generate Sekarang'
                                            : 'Generate Now',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Delete button if custom automation
                    if (isCustom) ...[
                      const SizedBox(height: 10),
                      Center(
                        child: TextButton.icon(
                          onPressed: () async {
                            Navigator.pop(ctx);
                            await StorageService()
                                .deleteCustomAutomation(_userKey, id);
                            await _loadData();
                            InAppNotificationService.show(
                              title: LocaleService.tr('delete'),
                              message: LocaleService().isIndonesian
                                  ? 'Template kustom berhasil dihapus'
                                  : 'Custom template deleted successfully',
                              type: NotificationType.system,
                            );
                          },
                          icon: const Icon(LucideIcons.trash2,
                              size: 14, color: Color(0xFFEF4444)),
                          label: Text(
                            LocaleService().isIndonesian
                                ? 'Hapus Template Kustom'
                                : 'Delete Custom Template',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFEF4444),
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
      },
    );
  }

  // Create Custom Automation Modal Sheet
  void _showCreateAutomationSheet() {
    HapticFeedback.lightImpact();
    final titleController = TextEditingController();
    final subtitleController = TextEditingController();
    final promptController = TextEditingController();
    String selectedCat =
        LocaleService().isIndonesian ? 'Ide & Kreatif' : 'Idea & Creative';

    final createCategories = LocaleService().isIndonesian
        ? [
            'Ide & Kreatif',
            'Coding & Tech',
            'Bisnis & Karir',
            'Marketing & Konten',
            'Edukasi & Belajar',
            'Bahasa & Penulisan',
          ]
        : [
            'Idea & Creative',
            'Coding & Tech',
            'Business & Career',
            'Marketing & Content',
            'Education & Study',
            'Language & Writing',
          ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
            final bottomPadding = MediaQuery.of(ctx).padding.bottom;

            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.88,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: SafeArea(
                top: false,
                bottom: true,
                child: Padding(
                  padding: EdgeInsets.only(
                    left: 20,
                    right: 20,
                    top: 16,
                    bottom: math.max(bottomInset, bottomPadding) + 12,
                  ),
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Handle Bar
                        Center(
                          child: Container(
                            width: 36,
                            height: 4,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE2E8F0),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        Text(
                          LocaleService().isIndonesian
                              ? 'Buat Template Otomatisasi'
                              : 'Create Automation Template',
                          style: const TextStyle(
                            fontSize: 17.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          LocaleService().isIndonesian
                              ? 'Simpan prompt kustom yang sering Anda gunakan untuk akses cepat'
                              : 'Save frequently used custom prompts for quick access',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Kategori Picker
                        Text(
                          LocaleService().isIndonesian
                              ? 'Pilih Kategori'
                              : 'Select Category',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF475569),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const ClampingScrollPhysics(),
                          child: Row(
                            children: createCategories.map((cat) {
                              final isSel = selectedCat == cat;
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: InkWell(
                                  onTap: () {
                                    setSheetState(() {
                                      selectedCat = cat;
                                    });
                                  },
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6.5),
                                    decoration: BoxDecoration(
                                      color: isSel
                                          ? const Color(0xFFE500AC)
                                          : const Color(0xFFF8FAFC),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: isSel
                                            ? const Color(0xFFE500AC)
                                            : const Color(0xFFE2E8F0),
                                      ),
                                    ),
                                    child: Text(
                                      cat,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: isSel
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: isSel
                                            ? Colors.white
                                            : const Color(0xFF475569),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Judul Input
                        Text(
                          LocaleService().isIndonesian
                              ? 'Judul Otomatisasi'
                              : 'Automation Title',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF475569),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFAFAFA),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFFE2E8F0),
                              width: 1,
                            ),
                          ),
                          child: TextField(
                            controller: titleController,
                            style: const TextStyle(fontSize: 13),
                            decoration: InputDecoration(
                              hintText: LocaleService().isIndonesian
                                  ? 'Contoh: Draft Email Klien:'
                                  : 'E.g.: Client Email Draft:',
                              hintStyle: const TextStyle(
                                  fontSize: 12, color: Color(0xFF94A3B8)),
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Subtitle Input
                        Text(
                          LocaleService().isIndonesian
                              ? 'Kutipan Singkat (Subtitle)'
                              : 'Short Subtitle',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF475569),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFAFAFA),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFFE2E8F0),
                              width: 1,
                            ),
                          ),
                          child: TextField(
                            controller: subtitleController,
                            style: const TextStyle(fontSize: 13),
                            decoration: InputDecoration(
                              hintText: LocaleService().isIndonesian
                                  ? 'Contoh: "Buat email penawaran resmi"'
                                  : 'E.g.: "Draft official proposal email"',
                              hintStyle: const TextStyle(
                                  fontSize: 12, color: Color(0xFF94A3B8)),
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Prompt Template Input
                        Text(
                          LocaleService().isIndonesian
                              ? 'Isi Prompt AI'
                              : 'AI Prompt Content',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF475569),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFAFAFA),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFFE2E8F0),
                              width: 1,
                            ),
                          ),
                          child: TextField(
                            controller: promptController,
                            maxLines: 3,
                            style: const TextStyle(fontSize: 13),
                            decoration: InputDecoration(
                              hintText: LocaleService().isIndonesian
                                  ? 'Tuliskan prompt lengkap yang akan dikirim ke AI...'
                                  : 'Type the full prompt to send to AI...',
                              hintStyle: const TextStyle(
                                  fontSize: 12, color: Color(0xFF94A3B8)),
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Submit Button
                        Container(
                          width: double.infinity,
                          height: 48,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFE500AC), Color(0xFFC70094)],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFE500AC)
                                    .withValues(alpha: 0.25),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () async {
                                final title = titleController.text.trim();
                                final subtitle = subtitleController.text.trim();
                                final prompt = promptController.text.trim();

                                if (title.isEmpty || prompt.isEmpty) {
                                  InAppNotificationService.show(
                                    title: LocaleService().isIndonesian
                                        ? 'Peringatan'
                                        : 'Warning',
                                    message: LocaleService().isIndonesian
                                        ? 'Judul dan Prompt tidak boleh kosong'
                                        : 'Title and Prompt cannot be empty',
                                    type: NotificationType.alert,
                                  );
                                  return;
                                }

                                final newItem = {
                                  'id':
                                      'custom_${DateTime.now().millisecondsSinceEpoch}',
                                  'isCustom': true,
                                  'category': selectedCat,
                                  'title': title.endsWith(':')
                                      ? title
                                      : '$title:',
                                  'subtitle': subtitle.isNotEmpty
                                      ? (subtitle.startsWith('"')
                                          ? subtitle
                                          : '"$subtitle"')
                                      : '"Custom template"',
                                  'prompt': prompt,
                                  'tags': LocaleService().isIndonesian
                                      ? ['Kustom', 'Pribadi']
                                      : ['Custom', 'Personal'],
                                };

                                await StorageService()
                                    .saveCustomAutomation(_userKey, newItem);
                                await _loadData();

                                if (ctx.mounted) {
                                  Navigator.pop(ctx);
                                }
                                InAppNotificationService.show(
                                  title: LocaleService().isIndonesian
                                      ? 'Tersimpan'
                                      : 'Saved',
                                  message: LocaleService().isIndonesian
                                      ? 'Template kustom berhasil disimpan!'
                                      : 'Custom template saved successfully!',
                                  type: NotificationType.success,
                                );
                              },
                              child: Center(
                                child: Text(
                                  LocaleService().isIndonesian
                                      ? 'Simpan Template'
                                      : 'Save Template',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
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
      },
    );
  }
}
