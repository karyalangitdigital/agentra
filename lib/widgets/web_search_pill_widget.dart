import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../services/locale_service.dart';

class WebSearchPillWidget extends StatefulWidget {
  final bool isSearching;
  final int searchDurationSeconds;
  final List<Map<String, String>> sources;
  final String? query;

  const WebSearchPillWidget({
    super.key,
    required this.isSearching,
    this.searchDurationSeconds = 0,
    this.sources = const [],
    this.query,
  });

  @override
  State<WebSearchPillWidget> createState() => _WebSearchPillWidgetState();
}

class _WebSearchPillWidgetState extends State<WebSearchPillWidget>
    with SingleTickerProviderStateMixin {
  bool _isExpanded = false;
  late AnimationController _animController;
  int _timerSeconds = 1;
  Timer? _liveTimer;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    if (widget.isSearching) {
      _liveTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (mounted && widget.isSearching) {
          setState(() {
            _timerSeconds++;
          });
        }
      });
    } else {
      _timerSeconds = widget.searchDurationSeconds > 0
          ? widget.searchDurationSeconds
          : 2;
    }
  }

  @override
  void didUpdateWidget(covariant WebSearchPillWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isSearching && !widget.isSearching) {
      _liveTimer?.cancel();
      _timerSeconds = widget.searchDurationSeconds > 0
          ? widget.searchDurationSeconds
          : _timerSeconds;
    }
  }

  @override
  void dispose() {
    _liveTimer?.cancel();
    _animController.dispose();
    super.dispose();
  }

  void _onSourceTap(Map<String, String> source) {
    HapticFeedback.lightImpact();
    final url = source['url'] ?? '';
    if (url.isNotEmpty) {
      Clipboard.setData(ClipboardData(text: url));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isIndo = LocaleService().isIndonesian;

    // Deduplicate sources by normalized domain/title
    final seen = <String>{};
    final displaySources = widget.sources.where((src) {
      final domain = (src['source'] ?? '').trim().toLowerCase();
      final title = (src['title'] ?? '').trim().toLowerCase();
      final key = domain.isNotEmpty ? domain : title;
      if (key.isEmpty || seen.contains(key)) return false;
      seen.add(key);
      return true;
    }).toList();
    final sourceCount = displaySources.length;

    final searchingLabel = isIndo
        ? 'Menelusuri data terkini dari berbagai sumber...'
        : 'Checking current data across multiple sources...';

    final doneLabel = isIndo
        ? 'Ditelusuri dari berbagai sumber web'
        : 'Searched across multiple sources';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.isSearching || widget.sources.isEmpty
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _isExpanded = !_isExpanded;
                      });
                    },
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
              hoverColor: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Animated Pulsing Globe / Sparkle Icon
                    if (widget.isSearching)
                      FadeTransition(
                        opacity: Tween<double>(begin: 0.4, end: 1.0).animate(
                          CurvedAnimation(
                            parent: _animController,
                            curve: Curves.easeInOut,
                          ),
                        ),
                        child: Container(
                          width: 18,
                          height: 18,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFFFFF0F8),
                          ),
                          child: const Center(
                            child: Icon(
                              LucideIcons.globe,
                              size: 11,
                              color: Color(0xFFE500AC),
                            ),
                          ),
                        ),
                      )
                    else
                      Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFFE500AC).withValues(alpha: 0.1),
                        ),
                        child: const Center(
                          child: Icon(
                            LucideIcons.globe,
                            size: 11,
                            color: Color(0xFFE500AC),
                          ),
                        ),
                      ),
                    const SizedBox(width: 8),

                    // Label Text
                    Flexible(
                      child: Text(
                        widget.isSearching ? searchingLabel : doneLabel,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: widget.isSearching
                              ? const Color(0xFFE500AC)
                              : const Color(0xFF475569),
                          letterSpacing: -0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),

                    const SizedBox(width: 8),

                    // Timer / Count Badge (e.g. "8s" or "3")
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        widget.isSearching
                            ? '${_timerSeconds}s'
                            : (sourceCount > 0 ? '$sourceCount' : '${_timerSeconds}s'),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ),

                    if (!widget.isSearching && widget.sources.isNotEmpty) ...[
                      const SizedBox(width: 4),
                      Icon(
                        _isExpanded
                            ? LucideIcons.chevronDown
                            : LucideIcons.chevronRight,
                        size: 14,
                        color: const Color(0xFF94A3B8),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

          // Expanded Sources List (Clean & Borderless)
          if (_isExpanded && displaySources.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4, left: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isIndo ? 'Sumber Terverifikasi:' : 'Verified Sources:',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF475569),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 14,
                    runSpacing: 8,
                    children: displaySources.map((src) {
                      final title = src['title'] ?? 'Sumber';
                      final domain = src['source'] ?? 'Web';
                      return InkWell(
                        onTap: () => _onSourceTap(src),
                        borderRadius: BorderRadius.circular(6),
                        splashColor: Colors.transparent,
                        highlightColor: Colors.transparent,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 5,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                LucideIcons.externalLink,
                                size: 13.5,
                                color: Color(0xFFE500AC),
                              ),
                              const SizedBox(width: 6),
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 200),
                                child: Text(
                                  domain.isNotEmpty ? domain : title,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF1E293B),
                                    decoration: TextDecoration.underline,
                                    decorationColor: Color(0xFFCBD5E1),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
