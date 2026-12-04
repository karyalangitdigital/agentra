import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_highlighter/flutter_highlighter.dart';
import 'package:flutter_highlighter/themes/atom-one-dark.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'custom_icons.dart';

class CodeElementBuilder extends MarkdownElementBuilder {
  final bool isStreaming;

  CodeElementBuilder({this.isStreaming = false});

  @override
  Widget? visitElementAfter(md.Element element, TextStyle? preferredStyle) {
    bool isBlock = element.textContent.contains('\n');
    String language = '';

    if (isBlock && element.attributes.containsKey('class')) {
      final String className = element.attributes['class']!;
      if (className.startsWith('language-')) {
        language = className.substring(9);
      }
    }

    if (isBlock) {
      return CollapsibleCodeBlock(
        code: element.textContent.trimRight(),
        language: language,
        isStreaming: isStreaming,
      );
    } else {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: const Color(0xFFFDF2F8),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          element.textContent,
          style: const TextStyle(
            color: Color(0xFFE500AC),
            fontFamily: 'monospace',
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }
  }
}

class CollapsibleCodeBlock extends StatefulWidget {
  final String code;
  final String language;
  final bool isStreaming;

  const CollapsibleCodeBlock({
    super.key,
    required this.code,
    required this.language,
    required this.isStreaming,
  });

  @override
  State<CollapsibleCodeBlock> createState() => _CollapsibleCodeBlockState();
}

class _CollapsibleCodeBlockState extends State<CollapsibleCodeBlock> {
  bool _isExpanded = true;

  @override
  Widget build(BuildContext context) {
    // Determine if code is long (more than 10 lines)
    final int lineCount = '\n'.allMatches(widget.code).length + 1;
    final bool isLongCode = lineCount > 10;
    
    // Automatically expanded if streaming, manually expanded, or if it's short code
    final bool shouldExpand = widget.isStreaming || _isExpanded || !isLongCode;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: const Color(0xFF282C34),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF1E1E2E), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Code header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            color: const Color(0xFF1E1E2E),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.language.isEmpty ? 'CODE' : widget.language.toUpperCase(),
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                Row(
                  children: [
                    // Expand/Collapse Icon Button
                    if (isLongCode && !widget.isStreaming)
                      InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _isExpanded = !_isExpanded;
                          });
                        },
                        borderRadius: BorderRadius.circular(6),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                          child: Row(
                            children: [
                              Icon(
                                _isExpanded ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                                size: 15,
                                color: const Color(0xFF94A3B8),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _isExpanded ? 'Collapse' : 'Expand',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF94A3B8),
                                  fontWeight: FontWeight.w600,
                                ),
                              )
                            ],
                          ),
                        ),
                      ),
                    
                    if (isLongCode && !widget.isStreaming)
                      const SizedBox(width: 4),

                    // Copy Icon
                    Builder(
                      builder: (context) => InkWell(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          Clipboard.setData(ClipboardData(text: widget.code));
                        },
                        borderRadius: BorderRadius.circular(6),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                          child: Row(
                            children: [
                              CopyCustomIcon(
                                size: 13,
                                color: Color(0xFF94A3B8),
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Copy',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF94A3B8),
                                  fontWeight: FontWeight.w600,
                                ),
                              )
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Code content with syntax highlighting and collapse wrapper
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: Container(
              height: shouldExpand ? null : 200, // Max height when collapsed
              width: double.infinity,
              color: const Color(0xFF282C34),
              child: Stack(
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.all(14),
                    child: HighlightView(
                      widget.code,
                      language: widget.language.isEmpty ? 'plaintext' : widget.language,
                      theme: atomOneDarkTheme,
                      padding: EdgeInsets.zero,
                      textStyle: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ),
                  
                  // Gradient fade at bottom when collapsed
                  if (!shouldExpand)
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      height: 60,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              const Color(0xFF282C34),
                              const Color(0xFF282C34).withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
