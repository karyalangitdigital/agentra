import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:markdown/markdown.dart' as md;

/// Custom Markdown Element Builder that transforms markdown tables
/// into executive, publication-grade PDF style tables with clean zebra striping,
/// comfortable cell padding, and horizontal scrollability.
class TableElementBuilder extends MarkdownElementBuilder {
  @override
  Widget? visitElementAfter(md.Element element, TextStyle? preferredStyle) {
    if (element.tag != 'table') return null;

    final headers = <String>[];
    final rows = <List<String>>[];

    void extractFromElement(md.Node node) {
      if (node is! md.Element) return;

      if (node.tag == 'thead') {
        for (final tr in node.children ?? []) {
          if (tr is md.Element && tr.tag == 'tr') {
            for (final th in tr.children ?? []) {
              if (th is md.Element && (th.tag == 'th' || th.tag == 'td')) {
                headers.add(th.textContent.trim());
              }
            }
          }
        }
      } else if (node.tag == 'tbody') {
        for (final tr in node.children ?? []) {
          if (tr is md.Element && tr.tag == 'tr') {
            final row = <String>[];
            for (final td in tr.children ?? []) {
              if (td is md.Element && (td.tag == 'td' || td.tag == 'th')) {
                row.add(td.textContent.trim());
              }
            }
            if (row.isNotEmpty) {
              rows.add(row);
            }
          }
        }
      } else if (node.tag == 'tr') {
        final row = <String>[];
        bool isHeaderRow = false;
        for (final cell in node.children ?? []) {
          if (cell is md.Element) {
            if (cell.tag == 'th') isHeaderRow = true;
            row.add(cell.textContent.trim());
          }
        }
        if (isHeaderRow && headers.isEmpty) {
          headers.addAll(row);
        } else if (row.isNotEmpty) {
          rows.add(row);
        }
      } else {
        for (final child in node.children ?? []) {
          extractFromElement(child);
        }
      }
    }

    for (final child in element.children ?? []) {
      extractFromElement(child);
    }

    if (headers.isEmpty && rows.isEmpty) {
      return null;
    }

    return PdfStyleTableWidget(
      headers: headers,
      rows: rows,
    );
  }
}

class PdfStyleTableWidget extends StatelessWidget {
  final List<String> headers;
  final List<List<String>> rows;

  const PdfStyleTableWidget({
    super.key,
    required this.headers,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    final int columnCount = math.max(
      headers.length,
      rows.isNotEmpty
          ? rows.map((r) => r.length).reduce(math.max)
          : 0,
    );

    if (columnCount == 0) return const SizedBox.shrink();

    // Determine appropriate column minimum width based on content
    double getColumnMinWidth(int colIndex) {
      final headerText = colIndex < headers.length ? headers[colIndex] : '';
      if (headerText.length <= 4 && (headerText.toLowerCase().contains('no') || headerText == '#' || headerText.toLowerCase() == 'id')) {
        return 60.0;
      }
      if (headerText.length <= 8) {
        return 90.0;
      }
      return 140.0;
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Table with Horizontal Scrolling
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: IntrinsicWidth(
              child: Table(
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                columnWidths: {
                  for (int i = 0; i < columnCount; i++)
                    i: IntrinsicColumnWidth(flex: 1.0),
                },
                border: const TableBorder(
                  horizontalInside: BorderSide(
                    color: Color(0xFFF1F5F9),
                    width: 1.0,
                  ),
                  verticalInside: BorderSide(
                    color: Color(0xFFF1F5F9),
                    width: 1.0,
                  ),
                ),
                children: [
                  // 1. Header Row
                  if (headers.isNotEmpty)
                    TableRow(
                      decoration: const BoxDecoration(
                        color: Color(0xFFF8FAFC),
                        border: Border(
                          bottom: BorderSide(
                            color: Color(0xFFCBD5E1),
                            width: 1.5,
                          ),
                        ),
                      ),
                      children: List.generate(columnCount, (index) {
                        final text = index < headers.length ? headers[index] : '';
                        final minW = getColumnMinWidth(index);

                        return Container(
                          constraints: BoxConstraints(minWidth: minW),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          child: Text(
                            text,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1E293B),
                              letterSpacing: -0.2,
                              height: 1.3,
                            ),
                          ),
                        );
                      }),
                    ),

                  // 2. Body Rows with Professional Zebra Striping
                  for (int r = 0; r < rows.length; r++)
                    TableRow(
                      decoration: BoxDecoration(
                        color: r % 2 == 1
                            ? const Color(0xFFF8FAFC).withValues(alpha: 0.6)
                            : Colors.white,
                      ),
                      children: List.generate(columnCount, (c) {
                        final row = rows[r];
                        final text = c < row.length ? row[c] : '';
                        final minW = getColumnMinWidth(c);

                        return Container(
                          constraints: BoxConstraints(minWidth: minW),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Text(
                            text,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w400,
                              color: Color(0xFF334155),
                              height: 1.45,
                            ),
                          ),
                        );
                      }),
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
