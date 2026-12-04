import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
import 'locale_service.dart';

enum NotificationType {
  otp,
  alert,
  message,
  system,
  success,
}

class InAppNotificationItem {
  final String id;
  final String title;
  final String message;
  final NotificationType type;
  final DateTime createdAt;
  final String? otpCode;
  final String? actionLabel;

  InAppNotificationItem({
    required this.id,
    required this.title,
    required this.message,
    this.type = NotificationType.otp,
    required this.createdAt,
    this.otpCode,
    this.actionLabel,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'message': message,
        'type': type.name,
        'createdAt': createdAt.toIso8601String(),
        'otpCode': otpCode,
        'actionLabel': actionLabel,
      };

  factory InAppNotificationItem.fromJson(Map<String, dynamic> json) {
    return InAppNotificationItem(
      id: json['id'] as String? ?? 'notif_${DateTime.now().millisecondsSinceEpoch}',
      title: json['title'] as String? ?? 'Notification',
      message: json['message'] as String? ?? '',
      type: NotificationType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => NotificationType.otp,
      ),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      otpCode: json['otpCode'] as String?,
      actionLabel: json['actionLabel'] as String?,
    );
  }
}

class InAppNotificationService {
  static final InAppNotificationService _instance =
      InAppNotificationService._internal();
  factory InAppNotificationService() => _instance;
  InAppNotificationService._internal();

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static const String _storageKey = 'local_in_app_notifications_history';

  OverlayEntry? _currentOverlay;
  Timer? _autoDismissTimer;

  final List<InAppNotificationItem> _history = [];
  final StreamController<List<InAppNotificationItem>> _historyController =
      StreamController<List<InAppNotificationItem>>.broadcast();

  Stream<List<InAppNotificationItem>> get historyStream =>
      _historyController.stream;
  List<InAppNotificationItem> get history => List.unmodifiable(_history);

  /// Initialize local notification history from storage
  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null) {
        final List<dynamic> list = jsonDecode(raw);
        _history.clear();
        for (final item in list) {
          _history.add(InAppNotificationItem.fromJson(item));
        }
        _historyController.add(_history);
      }
    } catch (_) {}
  }

  /// Save history locally
  Future<void> _saveHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = _history.take(50).map((e) => e.toJson()).toList();
      await prefs.setString(_storageKey, jsonEncode(list));
      _historyController.add(_history);
    } catch (_) {}
  }

  /// Show In-App Floating Notification Banner
  static void show({
    BuildContext? context,
    required String title,
    required String message,
    String? otpCode,
    VoidCallback? onAction,
    VoidCallback? onTap,
    String? actionLabel,
    Duration duration = const Duration(seconds: 7),
    NotificationType type = NotificationType.otp,
  }) {
    _instance._showInternal(
      context: context,
      title: title,
      message: message,
      otpCode: otpCode,
      onAction: onAction,
      onTap: onTap,
      actionLabel: actionLabel,
      duration: duration,
      type: type,
    );
  }

  /// Quick notice banner that appears at top for alerts, successes, or messages
  static void showNotice({
    BuildContext? context,
    required String message,
    String? title,
    VoidCallback? onAction,
    String? actionLabel,
    NotificationType type = NotificationType.message,
    Duration duration = const Duration(seconds: 3),
  }) {
    show(
      context: context,
      title: title ??
          (type == NotificationType.alert
              ? 'Peringatan'
              : (type == NotificationType.success ? 'Berhasil' : 'Info')),
      message: message,
      onAction: onAction,
      actionLabel: actionLabel,
      type: type,
      duration: duration,
    );
  }

  void _showInternal({
    BuildContext? context,
    required String title,
    required String message,
    String? otpCode,
    VoidCallback? onAction,
    VoidCallback? onTap,
    String? actionLabel,
    required Duration duration,
    NotificationType type = NotificationType.otp,
  }) {
    // Dismiss existing
    dismiss();

    // Haptics & System sound alert feedback (Option 1)
    try {
      SystemSound.play(SystemSoundType.alert);
      HapticFeedback.mediumImpact();
    } catch (_) {}

    // Save to local history
    final newItem = InAppNotificationItem(
      id: 'notif_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      message: message,
      type: type,
      createdAt: DateTime.now(),
      otpCode: otpCode,
      actionLabel: actionLabel,
    );
    _history.insert(0, newItem);
    _saveHistory();

    // Resolve overlay state
    final overlayState = context != null
        ? Overlay.maybeOf(context)
        : navigatorKey.currentState?.overlay;

    if (overlayState == null) return;

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (ctx) => _InAppNotificationWidget(
        item: newItem,
        onDismiss: () => dismiss(),
        onTap: () {
          dismiss();
          onTap?.call();
        },
        onAction: onAction != null
            ? () {
                dismiss();
                onAction();
              }
            : null,
      ),
    );

    _currentOverlay = entry;
    overlayState.insert(entry);

    // Auto dismiss timer
    _autoDismissTimer = Timer(duration, () {
      dismiss();
    });
  }

  /// Dismiss active notification banner
  void dismiss() {
    _autoDismissTimer?.cancel();
    _autoDismissTimer = null;
    if (_currentOverlay != null) {
      try {
        _currentOverlay?.remove();
      } catch (_) {}
      _currentOverlay = null;
    }
  }

  /// Clear all notifications history
  Future<void> clearHistory() async {
    _history.clear();
    await _saveHistory();
  }
}

class _InAppNotificationWidget extends StatefulWidget {
  final InAppNotificationItem item;
  final VoidCallback onDismiss;
  final VoidCallback? onTap;
  final VoidCallback? onAction;

  const _InAppNotificationWidget({
    required this.item,
    required this.onDismiss,
    this.onTap,
    this.onAction,
  });

  @override
  State<_InAppNotificationWidget> createState() =>
      _InAppNotificationWidgetState();
}

class _InAppNotificationWidgetState extends State<_InAppNotificationWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _slideAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  double _dragOffsetY = 0;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _slideAnimation = Tween<double>(begin: -100.0, end: 0.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutBack),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );

    _scaleAnimation = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );

    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _dismissWithAnimation() async {
    await _animController.reverse();
    widget.onDismiss();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final topPadding = media.padding.top;

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Material(
        color: Colors.transparent,
        child: AnimatedBuilder(
          animation: _animController,
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(0, _slideAnimation.value + _dragOffsetY),
              child: Opacity(
                opacity: _fadeAnimation.value.clamp(0.0, 1.0),
                child: Transform.scale(
                  scale: _scaleAnimation.value,
                  child: child,
                ),
              ),
            );
          },
          child: GestureDetector(
            onVerticalDragUpdate: (details) {
              if (details.primaryDelta != null && details.primaryDelta! < 0) {
                setState(() {
                  _dragOffsetY += details.primaryDelta!;
                });
              }
            },
            onVerticalDragEnd: (details) {
              if (_dragOffsetY < -20 ||
                  (details.primaryVelocity != null &&
                      details.primaryVelocity! < -300)) {
                _dismissWithAnimation();
              } else {
                setState(() => _dragOffsetY = 0);
              }
            },
            onTap: widget.onTap ?? widget.onAction,
            child: Container(
              margin: EdgeInsets.only(
                top: math.max(topPadding, 12.0) + 8.0,
                left: 14,
                right: 14,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFE500AC).withValues(alpha: 0.18),
                    blurRadius: 28,
                    spreadRadius: 2,
                    offset: const Offset(0, 10),
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: const Color(0xFFE500AC).withValues(alpha: 0.25),
                        width: 1.2,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Row: Icon + Title + Timestamp + Close
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Glowing App/Type Icon
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFFFF007A),
                                    Color(0xFFE500AC),
                                    Color(0xFFB8008B),
                                  ],
                                ),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFE500AC)
                                        .withValues(alpha: 0.4),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              padding: const EdgeInsets.all(5),
                              child: Center(
                                child: Image.asset(
                                  'assets/images/logo_agentra.png',
                                  width: 26,
                                  height: 26,
                                  fit: BoxFit.contain,
                                  errorBuilder: (ctx, err, stack) => const Text(
                                    'A',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),

                            // Header Text & App Name
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        widget.item.title,
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF1E293B),
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                      const Spacer(),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF1F5F9),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          LocaleService().isIndonesian
                                              ? 'Baru saja'
                                              : 'Just now',
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    widget.item.message,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w400,
                                      color: Color(0xFF475569),
                                      height: 1.3,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),

                            // Close 'X' Button
                            const SizedBox(width: 6),
                            InkWell(
                              onTap: _dismissWithAnimation,
                              borderRadius: BorderRadius.circular(16),
                              child: Padding(
                                padding: const EdgeInsets.all(4.0),
                                child: Icon(
                                  LucideIcons.x,
                                  size: 16,
                                  color: Colors.grey.shade400,
                                ),
                              ),
                            ),
                          ],
                        ),

                        // OTP Special Action Row (if otpCode present)
                        if (widget.item.otpCode != null &&
                            widget.item.otpCode!.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF0F8),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0xFFFCE1F2),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  LucideIcons.shieldCheck,
                                  size: 18,
                                  color: Color(0xFFE500AC),
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'Kode OTP: ',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF831843),
                                  ),
                                ),
                                Text(
                                  widget.item.otpCode!,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFFE500AC),
                                    letterSpacing: 3.0,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                                const Spacer(),

                                // Action Button: Isi Otomatis
                                InkWell(
                                  onTap: widget.onAction ??
                                      () {
                                        Clipboard.setData(ClipboardData(
                                            text: widget.item.otpCode!));
                                        _dismissWithAnimation();
                                      },
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      gradient: AppTheme.primaryButtonGradient,
                                      borderRadius: BorderRadius.circular(10),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFFE500AC)
                                              .withValues(alpha: 0.3),
                                          blurRadius: 6,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Center(
                                      child: Text(
                                        widget.item.actionLabel ??
                                            'Isi Otomatis',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
