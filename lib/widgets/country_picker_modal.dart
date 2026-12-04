import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_theme.dart';

class CountryPickerModal extends StatefulWidget {
  final String selectedCode;
  final Function(String flag, String code, String name) onSelect;

  const CountryPickerModal({
    super.key,
    required this.selectedCode,
    required this.onSelect,
  });

  @override
  State<CountryPickerModal> createState() => _CountryPickerModalState();
}

class _CountryPickerModalState extends State<CountryPickerModal> {
  final TextEditingController _searchController = TextEditingController();
  late String _currentSelectedCode;
  late String _currentSelectedFlag;
  late String _currentSelectedName;

  final List<Map<String, String>> _allCountries = [
    {'flag': '🇮🇩', 'code': '+62', 'name': 'Indonesia'},
    {'flag': '🇮🇳', 'code': '+91', 'name': 'India'},
    {'flag': '🇮🇷', 'code': '+98', 'name': 'Iran'},
    {'flag': '🇮🇪', 'code': '+353', 'name': 'Ireland'},
    {'flag': '🇮🇹', 'code': '+39', 'name': 'Italy'},
    {'flag': '🇯🇵', 'code': '+81', 'name': 'Japan'},
    {'flag': '🇲🇾', 'code': '+60', 'name': 'Malaysia'},
    {'flag': '🇸🇬', 'code': '+65', 'name': 'Singapore'},
    {'flag': '🇬🇧', 'code': '+44', 'name': 'United Kingdom'},
    {'flag': '🇺🇸', 'code': '+1', 'name': 'United States'},
    {'flag': '🇦🇺', 'code': '+61', 'name': 'Australia'},
    {'flag': '🇨🇳', 'code': '+86', 'name': 'China'},
    {'flag': '🇩🇪', 'code': '+49', 'name': 'Germany'},
    {'flag': '🇫🇷', 'code': '+33', 'name': 'France'},
    {'flag': '🇰🇷', 'code': '+82', 'name': 'South Korea'},
    {'flag': '🇸🇦', 'code': '+966', 'name': 'Saudi Arabia'},
  ];

  List<Map<String, String>> _filteredCountries = [];

  @override
  void initState() {
    super.initState();
    _currentSelectedCode = widget.selectedCode;
    final initial = _allCountries.firstWhere(
      (c) => c['code'] == widget.selectedCode,
      orElse: () => _allCountries.first,
    );
    _currentSelectedFlag = initial['flag']!;
    _currentSelectedName = initial['name']!;
    _filteredCountries = List.from(_allCountries);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearch(String query) {
    setState(() {
      if (query.trim().isEmpty) {
        _filteredCountries = List.from(_allCountries);
      } else {
        _filteredCountries = _allCountries.where((c) {
          final nameMatches =
              c['name']!.toLowerCase().contains(query.toLowerCase());
          final codeMatches = c['code']!.contains(query);
          return nameMatches || codeMatches;
        }).toList();
      }
    });
  }

  void _confirmSelection() {
    HapticFeedback.lightImpact();
    widget.onSelect(
      _currentSelectedFlag,
      _currentSelectedCode,
      _currentSelectedName,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      height: screenHeight * 0.72,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle bar
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),

          // Header Title: Choose your country
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Text(
              'Choose your country',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppTheme.textDark,
                letterSpacing: -0.2,
              ),
            ),
          ),

          // Search Field
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: const Color(0xFFE8E8EE),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 16),
                  const Icon(
                    LucideIcons.search,
                    color: Color(0xFF9E9EA8),
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: _onSearch,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppTheme.textDark,
                        fontWeight: FontWeight.w500,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Search Country...',
                        hintStyle: TextStyle(
                          color: Color(0xFFC4C4CE),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w400,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  if (_searchController.text.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        _searchController.clear();
                        _onSearch('');
                      },
                      child: const Padding(
                        padding: EdgeInsets.only(right: 14),
                        child: Icon(
                          LucideIcons.x,
                          size: 16,
                          color: Color(0xFF9E9EA8),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 6),

          // Countries List with Dividers
          Expanded(
            child: _filteredCountries.isEmpty
                ? const Center(
                    child: Text(
                      'Negara tidak ditemukan',
                      style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                    ),
                  )
                : ListView.separated(
                    physics: const ClampingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    itemCount: _filteredCountries.length,
                    separatorBuilder: (context, index) => const Divider(
                      color: Color(0xFFF2F2F6),
                      height: 1,
                      thickness: 1,
                    ),
                    itemBuilder: (context, index) {
                      final item = _filteredCountries[index];
                      final isSelected = item['code'] == _currentSelectedCode;

                      return InkWell(
                        onTap: () {
                          setState(() {
                            _currentSelectedCode = item['code']!;
                            _currentSelectedFlag = item['flag']!;
                            _currentSelectedName = item['name']!;
                          });
                        },
                        splashColor: Colors.transparent,
                        highlightColor: Colors.transparent,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          child: Row(
                            children: [
                              // Flag
                              Text(
                                item['flag']!,
                                style: const TextStyle(fontSize: 20),
                              ),
                              const SizedBox(width: 14),

                              // Country Name & Code
                              Expanded(
                                child: Text(
                                  '${item['name']} (${item['code']})',
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppTheme.textDark,
                                    letterSpacing: -0.1,
                                  ),
                                ),
                              ),

                              // Radio Indicator
                              Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSelected
                                        ? AppTheme.primaryPink
                                        : const Color(0xFFE2E2EA),
                                    width: isSelected ? 5.5 : 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // Bottom Select Button
          Padding(
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 10,
              bottom: math.max(bottomPadding, 16.0) + 8.0,
            ),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _confirmSelection,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE500AC),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                child: const Text(
                  'Select',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
