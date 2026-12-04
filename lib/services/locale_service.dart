import 'package:material_ui/material_ui.dart';

class LocaleService {
  static final LocaleService _instance = LocaleService._internal();
  factory LocaleService() => _instance;
  LocaleService._internal();

  /// Global notifier for real-time app-wide language synchronization
  static final ValueNotifier<String> languageNotifier =
      ValueNotifier<String>('Indonesia');

  String get currentLanguage => languageNotifier.value;

  bool get isIndonesian {
    final lang = currentLanguage.toLowerCase().trim();
    if (lang == 'automatic (english)' || lang == 'english' || lang == 'en') {
      return false;
    }
    return lang.contains('indonesia') || lang == 'id';
  }

  void setLanguage(String lang) {
    languageNotifier.value = lang;
  }

  /// Dictionary of localized UI strings for English and Indonesian
  static const Map<String, Map<String, String>> _localizedValues = {
    // English
    'en': {
      // General & Common
      'app_name': 'Agentra',
      'save': 'Save',
      'cancel': 'Cancel',
      'delete': 'Delete',
      'clear_all': 'Clear All',
      'edit': 'Edit',
      'see_all': 'See all',
      'search': 'Search',
      'back': 'Back',
      'close': 'Close',
      'loading': 'Loading...',
      'success': 'Success',
      'error': 'Error',
      'undo': 'UNDO',
      'copied': 'Copied to clipboard',
      'generate_btn': 'Generate',
      'explore_btn': 'Explore',

      // Home Screen
      'home_headline': 'How may I assist you today?',
      'home_greeting': "Let's explore the world of AI with us",
      'home_input_hint': 'Message Agentra',
      'home_chip_brainstorm': 'Brainstorm',
      'home_chip_image': 'Image',
      'home_chip_code': 'Code',
      'home_new_chat': 'New Chat',
      'home_automation': 'Automation',
      'home_recently_chat': 'Recently Chat',
      'home_register': 'Register',
      'home_login': 'Login',
      'home_no_recent_chats': 'No recent chats yet',
      'home_topics': 'Topics',

      // Settings Screen
      'settings_title': 'Profile & Settings',
      'settings_app_section': 'APPLICATION',
      'settings_theme': 'Theme',
      'settings_subscription': 'Subscription',
      'settings_ai_model': 'AI Model',
      'settings_notification': 'Notification',
      'settings_data_controls': 'Data Controls',
      'settings_app_language': 'App Language',
      'settings_about_section': 'ABOUT',
      'settings_help_center': 'Help Center',
      'settings_terms': 'Terms of Use',
      'settings_privacy': 'Privacy Policy',
      'settings_license': 'License',
      'settings_save_btn': 'Save Settings',
      'settings_light_mode': 'Light mode',
      'settings_dark_mode': 'Dark mode',
      'settings_free_plan': 'Free Plan',
      'settings_pro_plan': 'Pro Plan',
      'settings_ai_engine_title': 'AI Model & Engine',
      'settings_server_url': 'LM Studio Server URL (Local)',
      'settings_api_key': 'DeepInfra / OpenAI API Key (Optional)',

      // Chat Screen
      'chat_input_hint': 'Type a message..',
      'chat_new_chat': 'New Chat',
      'chat_upgrade': 'Upgrade',
      'chat_pro_plan': 'Pro Plan',
      'chat_translating': 'Translating message...',
      'chat_translation_label_en': 'Translation (English)',
      'chat_translation_label_id': 'Translation (Bahasa Indonesia)',
      'chat_camera': 'Camera',
      'chat_photo_library': 'Photo Library',
      'chat_document': 'Document',
      'chat_audio_recording': 'Recording audio...',
      'chat_copied': 'Text copied to clipboard!',
      'chat_regenerate_prompt': 'Please explain the previous answer in a simpler way.',
      'chat_hide_translation': 'Hide Translation',
      'chat_show_translation': 'Show Translation',

      // App Language Screen
      'lang_title': 'App Language',
      'lang_auto_title': 'Automatic (English)',
      'lang_auto_desc': 'Enable Automatic settings to adjust preferences based on usage, ensuring optimal performance and seamless user experience.',
      'lang_auto_translate': 'Auto-Translate Chat Messages',
      'lang_auto_translate_desc': 'Automatically translate AI responses and messages to your selected language.',
      'lang_use_app_lang': 'Use App Language',

      // Saved Chats Screen
      'saved_chats_title': 'Saved Chats',
      'saved_chats_search_hint': 'Search chat..',
      'saved_chats_trending': 'Trending Topics',
      'saved_chats_media': 'Generated Images & Music',
      'saved_chats_media_empty': 'No generated media yet',
      'saved_chats_pinned': 'PINNED CHATS',
      'saved_chats_history': 'CONVERSATION HISTORY',
      'saved_chats_empty': 'No saved conversations found',
      'saved_chats_deleted': 'Deleted',

      // Data Controls Screen
      'data_control_title': 'Data Controls',
      'data_usage_section': 'DATA USAGE',
      'data_delete_usage': 'Delete Usage Data',
      'data_delete_usage_desc': 'Remove diagnostic logs',
      'data_clear_history': 'Clear Chat History',
      'data_clear_history_desc': 'Permanently clear all chat sessions',
      'data_pref_section': 'PREFERENCES',
      'data_voice': 'Voice for everyone',
      'data_voice_desc': 'Allow voice audio training',
      'data_archive': 'Archive Chat History',
      'data_archive_desc': 'Download chat archives',
      'data_access_section': 'DATA ACCESS',
      'data_manage_access': 'Manage Data Access',
      'data_delete_dialog_title': 'Delete Usage Data?',
      'data_delete_dialog_msg': 'This will permanently remove telemetry and diagnostic usage logs. Your chat history will remain safe.',
      'data_clear_dialog_title': 'Clear Chat History?',
      'data_clear_dialog_msg': 'Are you sure you want to clear all conversations? This action cannot be undone.',

      // Manage Data Access Screen
      'manage_data_title': 'Manage Data Access',
      'refine_for_all': 'Refine for All',
      'refine_for_all_desc': 'Emphasizes collaboration in improving experiences, focusing on feedback, and ensuring that every enhancement benefits each user equally.',
      'amplify_voices': 'Amplify Voices',
      'amplify_voices_desc': "Strengthening communication for all, fostering inclusivity, and ensuring everyone's voice is heard, valued, and impactful.",
      'archive_all_chat': 'Archive All Chat',
      'archive_all_chat_desc': 'All active conversations have been archived.',
      'delete_all_chat': 'Delete All Chat',
      'delete_all_chat_confirm': 'This action will delete all conversation history across all linked sessions permanently.',
      'delete_all_chat_success': 'All chat conversations have been deleted.',

      // Help Center Screen
      'help_title': 'Help Center',
      'help_search_hint': 'Search help topic..',
      'help_faq': 'Frequently Asked',
      'help_topics': 'HELP TOPICS',
      'help_contact': 'Contact Support',

      // Notification Screen
      'notif_title': 'Notifications',
      'notif_pref_section': 'PREFERENCES',
      'notif_badges': 'App Badges',
      'notif_badges_desc': 'Show unread count on icon',
      'notif_sound': 'Sound & Vibration',
      'notif_sound_desc': 'Play alert tones for messages',
      'notif_location': 'Location-based alerts',
      'notif_location_desc': 'Relevant updates for your region',
      'notif_test_section': 'TEST NOTIFICATION',
      'notif_test_btn': 'Send Test In-App Notification',
      'notif_in_app': 'In-App Notifications',
      'notif_marketing': 'Marketing & Updates',
      'notif_test': 'Test Notification',

      // Subscription Screen
      'sub_title': 'Subscriptions',
      'sub_headline': 'Unlock the Full Power of AI',
      'sub_get_started': 'Get Started',
      'sub_pro_monthly': 'Pro Monthly',
      'sub_pro_annual': 'Pro Annual',
      'sub_free_plan': 'Free Plan',
      'sub_current_plan': 'Current Plan',
      'sub_upgrade_pro': 'Upgrade to Pro',

      // Edit Profile Screen
      'edit_profile_title': 'Edit Profile',
      'edit_profile_name': 'Full Name',
      'edit_profile_email': 'Email Address',
      'edit_profile_password': 'Password',
      'edit_profile_save': 'Save Changes',

      // Recently Chat Screen
      'recently_chat_title': 'Recently Chat',
      'recently_chat_find_updates': 'Find to Get Updates',
      'recently_chat_trending': 'Trending Searches',
      'recently_chat_empty': 'No recent chats found',
      'recently_chat_empty_sub': 'Your new chats will be automatically synced here',

      // Trending Search Screen
      'trending_search_title': 'Trending Search',
      'top_featured_title': 'Top Featured',

      // Automation Gallery Screen
      'automation_title': 'Automations & Prompts',
      'automation_subtitle': 'ready-to-use templates',
      'automation_search_hint': 'Search automations, prompts, or keywords...',
      'automation_all': 'All',
      'automation_favorites': '⭐ Favorites',
      'automation_custom': '✨ My Custom',
      'automation_reset': 'Reset Filter',
      'automation_empty_title': 'No templates found',
      'automation_empty_sub': 'Try another keyword or clear search filter',

      // Onboarding Screen
      'onboarding_headline': 'Smart AI Companion for\nAnytime Assistance',
      'onboarding_subtitle': 'Your smart AI companion, ready to assist with answers, advice, and inspiration, keeping you informed and engaged anytime, anywhere you go.',
      'onboarding_card1_title': 'Instant Answers',
      'onboarding_card1_sub': 'Get quick, accurate responses to your questions in real-time.',
      'onboarding_card2_title': 'Personalized Advice',
      'onboarding_card2_sub': 'Receive tailored insights and advice based on your preferences and needs.',
      'onboarding_card3_title': 'Inspiration Anytime',
      'onboarding_card3_sub': 'Find fresh ideas, motivation, and creative solutions whenever you need them.',
      'onboarding_login_btn': 'Login',
      'onboarding_register_btn': 'Register',

      // Auth - Login Screen
      'auth_login_headline': 'Login to your account',
      'auth_username_email_hint': 'Username or Email',
      'auth_password_hint': 'Password',
      'auth_remember_me': 'Remember me',
      'auth_forgot_password': 'Forgot password?',
      'auth_sign_in_btn': 'Sign In',
      'auth_or_login_with': 'or Login with',
      'auth_login_google': 'Login with Google',
      'auth_login_apple': 'Login with Apple',
      'auth_dont_have_account': "Don't have an account? ",
      'auth_create_account': 'Create an Account',
      'auth_reset_password_title': 'Reset Password',
      'auth_reset_password_sub': 'Enter email/username and create a new password.',
      'auth_new_password_hint': 'New Password (min. 6 characters)',
      'auth_confirm_new_password_hint': 'Confirm New Password',
      'auth_save_and_login_btn': 'Save & Login',
      'auth_enter_email_username_err': 'Please enter your email or username.',
      'auth_enter_password_err': 'Please enter your password.',
      'auth_welcome_back': 'Welcome back',
      'auth_login_failed': 'Failed to sign in. Check email & password.',

      // Auth - Register Screen
      'auth_register_headline': 'Create new account',
      'auth_register_username_hint': 'Username',
      'auth_register_email_hint': 'Email',
      'auth_register_phone_hint': 'Phone number',
      'auth_register_confirm_password_hint': 'Confirm Password',
      'auth_register_btn': 'Register',
      'auth_already_have_account': 'Already have an account? ',
      'auth_login_link': 'Login',
      'auth_valid_email_err': 'Please enter a valid email address.',
      'auth_password_length_err': 'Password must be at least 6 characters.',
      'auth_password_mismatch_err': 'Password confirmation does not match.',
      'auth_register_failed': 'Failed to register account.',

      // Auth - OTP Verification Screen
      'auth_otp_title': 'Confirm your email',
      'auth_otp_sub': 'Please enter the 4-digit code we sent to your email to continue.',
      'auth_otp_resend_in': 'Resend in',
      'auth_otp_resend_code': 'Resend code',
      'auth_otp_continue_btn': 'Continue',
      'auth_otp_enter_code_err': 'Please enter the 4-digit verification code.',
      'auth_otp_invalid_err': 'Invalid OTP code.',
      'auth_otp_success': 'Email verification successful!',
      'auth_otp_new_sent': 'A new verification code has been sent!',

      // Auth - Enable Permission Screen
      'auth_perm_headline': 'Enable Permission',
      'auth_perm_sub': 'Allow access to enhance functionality and improve experience.',
      'auth_perm_notif_title': 'Notification Access',
      'auth_perm_notif_sub': 'Enable notifications to receive timely updates and stay informed about important alerts.',
      'auth_perm_cal_title': 'Calendar Access',
      'auth_perm_cal_sub': 'Grant calendar access to help schedule, track events, and receive smart AI reminders.',
      'auth_perm_loc_title': 'Location Access',
      'auth_perm_loc_sub': 'Allow location access for personalized recommendations and local support based on your area.',
      'auth_perm_file_title': 'Gallery or File Access',
      'auth_perm_file_sub': 'Provide gallery access to easily upload, share, and organize images or documents within the app.',
      'auth_perm_btn': 'Enable Permission',
    },

    // Indonesian
    'id': {
      // General & Common
      'app_name': 'Agentra',
      'save': 'Simpan',
      'cancel': 'Batal',
      'delete': 'Hapus',
      'clear_all': 'Hapus Semua',
      'edit': 'Ubah',
      'see_all': 'Lihat semua',
      'search': 'Cari',
      'back': 'Kembali',
      'close': 'Tutup',
      'loading': 'Memuat...',
      'success': 'Berhasil',
      'error': 'Terjadi Kesalahan',
      'undo': 'BATAL',
      'copied': 'Tersalin ke papan klip',
      'generate_btn': 'Mulai',
      'explore_btn': 'Jelajahi',

      // Home Screen
      'home_headline': 'Ada yang bisa saya bantu hari ini?',
      'home_greeting': 'Mari jelajahi dunia AI bersama kami',
      'home_input_hint': 'Ketik pesan ke Agentra',
      'home_chip_brainstorm': 'Ide',
      'home_chip_image': 'Gambar',
      'home_chip_code': 'Kode',
      'home_new_chat': 'Obrolan Baru',
      'home_automation': 'Otomatisasi',
      'home_recently_chat': 'Obrolan Terbaru',
      'home_register': 'Daftar',
      'home_login': 'Masuk',
      'home_no_recent_chats': 'Belum ada obrolan terbaru',
      'home_topics': 'Topik',

      // Settings Screen
      'settings_title': 'Profil & Pengaturan',
      'settings_app_section': 'APLIKASI',
      'settings_theme': 'Tema Tampilan',
      'settings_subscription': 'Langganan Paket',
      'settings_ai_model': 'Model & Mesin AI',
      'settings_notification': 'Pemberitahuan',
      'settings_data_controls': 'Kontrol Data & Privasi',
      'settings_app_language': 'Bahasa Aplikasi',
      'settings_about_section': 'TENTANG APLIKASI',
      'settings_help_center': 'Pusat Bantuan',
      'settings_terms': 'Ketentuan Layanan',
      'settings_privacy': 'Kebijakan Privasi',
      'settings_license': 'Lisensi Perangkat Lunak',
      'settings_save_btn': 'Simpan Pengaturan',
      'settings_light_mode': 'Mode Terang',
      'settings_dark_mode': 'Mode Gelap',
      'settings_free_plan': 'Paket Gratis',
      'settings_pro_plan': 'Paket Pro',
      'settings_ai_engine_title': 'Model & Mesin AI',
      'settings_server_url': 'URL Server LM Studio (Lokal)',
      'settings_api_key': 'DeepInfra / OpenAI API Key (Opsional)',

      // Chat Screen
      'chat_input_hint': 'Ketik pesan...',
      'chat_new_chat': 'Obrolan Baru',
      'chat_upgrade': 'Tingkatkan',
      'chat_pro_plan': 'Paket Pro',
      'chat_translating': 'Menerjemahkan pesan...',
      'chat_translation_label_en': 'Terjemahan (Bahasa Inggris)',
      'chat_translation_label_id': 'Terjemahan (Bahasa Indonesia)',
      'chat_camera': 'Kamera',
      'chat_photo_library': 'Galeri Foto',
      'chat_document': 'Dokumen',
      'chat_audio_recording': 'Merekam suara...',
      'chat_copied': 'Teks disalin ke papan klip!',
      'chat_regenerate_prompt': 'Tolong jelaskan kembali jawaban sebelumnya dengan cara yang lebih sederhana.',
      'chat_hide_translation': 'Sembunyikan Terjemahan',
      'chat_show_translation': 'Lihat Terjemahan',

      // App Language Screen
      'lang_title': 'Bahasa Aplikasi',
      'lang_auto_title': 'Otomatis (Bahasa Inggris)',
      'lang_auto_desc': 'Aktifkan pengaturan otomatis untuk menyesuaikan preferensi bahasa berdasarkan penggunaan, memastikan performa optimal dan pengalaman pengguna yang lancar.',
      'lang_auto_translate': 'Terjemahan Otomatis Percakapan',
      'lang_auto_translate_desc': 'Otomatis menerjemahkan jawaban AI dan obrolan sesuai bahasa yang dipilih.',
      'lang_use_app_lang': 'Gunakan Bahasa Aplikasi',

      // Saved Chats Screen
      'saved_chats_title': 'Obrolan Tersimpan',
      'saved_chats_search_hint': 'Cari obrolan...',
      'saved_chats_trending': 'Topik Populer & Tren',
      'saved_chats_media': 'Kreasi Gambar & Musik',
      'saved_chats_media_empty': 'Belum ada kreasi gambar & musik',
      'saved_chats_pinned': 'PIN CHAT',
      'saved_chats_history': 'RIWAYAT PERCAKAPAN',
      'saved_chats_empty': 'Tidak ada riwayat obrolan yang tersimpan',
      'saved_chats_deleted': 'Dihapus',

      // Data Controls Screen
      'data_control_title': 'Kontrol Data',
      'data_usage_section': 'PENGGUNAAN DATA',
      'data_delete_usage': 'Hapus Data Penggunaan',
      'data_delete_usage_desc': 'Hapus log diagnostik & telemetri',
      'data_clear_history': 'Hapus Semua Riwayat Chat',
      'data_clear_history_desc': 'Hapus semua percakapan secara permanen',
      'data_pref_section': 'PREFERENSI',
      'data_voice': 'Suara untuk Semua Orang',
      'data_voice_desc': 'Izinkan pembelajaran audio suara',
      'data_archive': 'Arsipkan Riwayat Chat',
      'data_archive_desc': 'Unduh arsip percakapan',
      'data_access_section': 'AKSES DATA',
      'data_manage_access': 'Kelola Akses Data',
      'data_delete_dialog_title': 'Hapus Data Penggunaan?',
      'data_delete_dialog_msg': 'Tindakan ini akan menghapus log diagnostik secara permanen. Riwayat chat Anda tetap aman.',
      'data_clear_dialog_title': 'Hapus Semua Riwayat Chat?',
      'data_clear_dialog_msg': 'Apakah Anda yakin ingin menghapus semua percakapan? Tindakan ini tidak dapat dibatalkan.',

      // Manage Data Access Screen
      'manage_data_title': 'Kelola Akses Data',
      'refine_for_all': 'Sempurnakan untuk Semua',
      'refine_for_all_desc': 'Mendorong kolaborasi dalam meningkatkan pengalaman pengguna, fokus pada masukan, dan memastikan setiap peningkatan bermanfaat merata.',
      'amplify_voices': 'Dengarkan Suara Pengguna',
      'amplify_voices_desc': "Memperkuat komunikasi bagi semua, memupuk inklusivitas, dan memastikan suara setiap pengguna didengar dan berdampak.",
      'archive_all_chat': 'Arsipkan Semua Riwayat Chat',
      'archive_all_chat_desc': 'Semua percakapan aktif telah berhasil diarsipkan.',
      'delete_all_chat': 'Hapus Semua Riwayat Chat',
      'delete_all_chat_confirm': 'Tindakan ini akan menghapus seluruh riwayat percakapan di semua sesi secara permanen.',
      'delete_all_chat_success': 'Semua riwayat percakapan telah berhasil dihapus.',

      // Help Center Screen
      'help_title': 'Pusat Bantuan',
      'help_search_hint': 'Cari topik bantuan...',
      'help_faq': 'Pertanyaan Umum',
      'help_topics': 'TOPIK BANTUAN',
      'help_contact': 'Hubungi Dukungan',

      // Notification Screen
      'notif_title': 'Pemberitahuan',
      'notif_pref_section': 'PREFERENSI',
      'notif_badges': 'Lencana Aplikasi',
      'notif_badges_desc': 'Tampilkan jumlah belum dibaca di ikon',
      'notif_sound': 'Suara & Getaran',
      'notif_sound_desc': 'Bunyikan nada saat pesan masuk',
      'notif_location': 'Peringatan Berbasis Lokasi',
      'notif_location_desc': 'Pembaruan relevan untuk wilayah Anda',
      'notif_test_section': 'UJI NOTIFIKASI',
      'notif_test_btn': 'Kirim Notifikasi Pengujian',
      'notif_in_app': 'Notifikasi Dalam Aplikasi',
      'notif_marketing': 'Pembaruan & Promo',
      'notif_test': 'Uji Notifikasi',

      // Subscription Screen
      'sub_title': 'Langganan Paket',
      'sub_headline': 'Buka Akses Penuh Semua Fitur AI',
      'sub_get_started': 'Mulai Sekarang',
      'sub_pro_monthly': 'Pro Bulanan',
      'sub_pro_annual': 'Pro Tahunan',
      'sub_free_plan': 'Paket Gratis',
      'sub_current_plan': 'Paket Saat Ini',
      'sub_upgrade_pro': 'Tingkatkan ke Pro',

      // Edit Profile Screen
      'edit_profile_title': 'Edit Profil',
      'edit_profile_name': 'Nama Lengkap',
      'edit_profile_email': 'Alamat Email',
      'edit_profile_password': 'Kata Sandi',
      'edit_profile_save': 'Simpan Perubahan',

      // Recently Chat Screen
      'recently_chat_title': 'Obrolan Terbaru',
      'recently_chat_find_updates': 'Temukan Pembaruan Menarik',
      'recently_chat_trending': 'Pencarian Populer',
      'recently_chat_empty': 'Belum ada riwayat obrolan terbaru',
      'recently_chat_empty_sub': 'Semua obrolan baru Anda akan otomatis tersinkronisasi di sini',

      // Trending Search Screen
      'trending_search_title': 'Pencarian Populer',
      'top_featured_title': 'Fitur Unggulan',

      // Automation Gallery Screen
      'automation_title': 'Otomatisasi & Prompt',
      'automation_subtitle': 'template siap pakai',
      'automation_search_hint': 'Cari otomatisasi, prompt, atau kata kunci...',
      'automation_all': 'Semua',
      'automation_favorites': '⭐ Favorit',
      'automation_custom': '✨ Kustom Saya',
      'automation_reset': 'Reset Filter',
      'automation_empty_title': 'Tidak ada template ditemukan',
      'automation_empty_sub': 'Coba kata kunci lain atau hapus pencarian',

      // Onboarding Screen
      'onboarding_headline': 'Asisten AI Cerdas untuk\nBantuan Kapan Saja',
      'onboarding_subtitle': 'Pendamping AI cerdas Anda, siap membantu dengan jawaban, saran, dan inspirasi, membuat Anda tetap terhubung kapan saja dan di mana saja.',
      'onboarding_card1_title': 'Jawaban Instan',
      'onboarding_card1_sub': 'Dapatkan respons cepat dan akurat untuk pertanyaan Anda secara real-time.',
      'onboarding_card2_title': 'Saran Personal',
      'onboarding_card2_sub': 'Terima wawasan dan saran yang dipersonalisasi sesuai kebutuhan Anda.',
      'onboarding_card3_title': 'Inspirasi Kapan Saja',
      'onboarding_card3_sub': 'Temukan ide-ide segar, motivasi, dan solusi kreatif kapan pun Anda butuhkan.',
      'onboarding_login_btn': 'Masuk',
      'onboarding_register_btn': 'Daftar',

      // Auth - Login Screen
      'auth_login_headline': 'Masuk ke akun Anda',
      'auth_username_email_hint': 'Username atau Email',
      'auth_password_hint': 'Kata Sandi',
      'auth_remember_me': 'Ingat saya',
      'auth_forgot_password': 'Lupa kata sandi?',
      'auth_sign_in_btn': 'Masuk',
      'auth_or_login_with': 'atau Masuk dengan',
      'auth_login_google': 'Masuk dengan Google',
      'auth_login_apple': 'Masuk dengan Apple',
      'auth_dont_have_account': 'Belum punya akun? ',
      'auth_create_account': 'Buat Akun Baru',
      'auth_reset_password_title': 'Atur Ulang Kata Sandi',
      'auth_reset_password_sub': 'Masukkan email/username dan buat kata sandi baru.',
      'auth_new_password_hint': 'Kata Sandi Baru (min. 6 karakter)',
      'auth_confirm_new_password_hint': 'Konfirmasi Kata Sandi Baru',
      'auth_save_and_login_btn': 'Simpan & Masuk',
      'auth_enter_email_username_err': 'Silakan masukkan email atau username Anda.',
      'auth_enter_password_err': 'Silakan masukkan kata sandi.',
      'auth_welcome_back': 'Selamat datang kembali',
      'auth_login_failed': 'Gagal masuk. Periksa email & kata sandi.',

      // Auth - Register Screen
      'auth_register_headline': 'Buat akun baru',
      'auth_register_username_hint': 'Username',
      'auth_register_email_hint': 'Alamat Email',
      'auth_register_phone_hint': 'Nomor Telepon',
      'auth_register_confirm_password_hint': 'Konfirmasi Kata Sandi',
      'auth_register_btn': 'Daftar Sekarang',
      'auth_already_have_account': 'Sudah punya akun? ',
      'auth_login_link': 'Masuk',
      'auth_valid_email_err': 'Silakan masukkan alamat email yang valid.',
      'auth_password_length_err': 'Kata sandi harus minimal 6 karakter.',
      'auth_password_mismatch_err': 'Konfirmasi kata sandi tidak cocok. Pastikan kedua kolom sama.',
      'auth_register_failed': 'Gagal mendaftar akun.',

      // Auth - OTP Verification Screen
      'auth_otp_title': 'Konfirmasi email Anda',
      'auth_otp_sub': 'Silakan masukkan 4 digit kode yang kami kirimkan ke email Anda untuk melanjutkan.',
      'auth_otp_resend_in': 'Kirim ulang dalam',
      'auth_otp_resend_code': 'Kirim ulang kode',
      'auth_otp_continue_btn': 'Lanjutkan',
      'auth_otp_enter_code_err': 'Silakan masukkan 4 digit kode verifikasi.',
      'auth_otp_invalid_err': 'Kode OTP tidak valid.',
      'auth_otp_success': 'Verifikasi email berhasil!',
      'auth_otp_new_sent': 'Kode verifikasi baru telah dikirim!',

      // Auth - Enable Permission Screen
      'auth_perm_headline': 'Aktifkan Izin Akses',
      'auth_perm_sub': 'Izinkan akses untuk meningkatkan fungsionalitas dan pengalaman terbaik.',
      'auth_perm_notif_title': 'Akses Pemberitahuan',
      'auth_perm_notif_sub': 'Aktifkan notifikasi untuk menerima info terkini dan pembaruan penting.',
      'auth_perm_cal_title': 'Akses Kalender',
      'auth_perm_cal_sub': 'Izinkan akses kalender untuk menjadwalkan agenda dan pengingat pintar AI.',
      'auth_perm_loc_title': 'Akses Lokasi',
      'auth_perm_loc_sub': 'Izinkan akses lokasi untuk rekomendasi personal dan dukungan lokal wilayah Anda.',
      'auth_perm_file_title': 'Akses Galeri & File',
      'auth_perm_file_sub': 'Izinkan akses galeri untuk mengunggah dan membagikan gambar serta dokumen.',
      'auth_perm_btn': 'Aktifkan Izin Akses',
    },
  };

  /// Translate key according to currently active language
  static String tr(String key) {
    final langCode = _instance.isIndonesian ? 'id' : 'en';
    return _localizedValues[langCode]?[key] ??
        _localizedValues['en']?[key] ??
        key;
  }

  /// Localized Automations / Prompts for Home Screen and Gallery
  static List<Map<String, dynamic>> getAutomationCards() {
    final isId = _instance.isIndonesian;
    if (isId) {
      return [
        {
          'id': 'auto_1',
          'category': 'Ide & Kreatif',
          'title': 'Pemahaman AI:',
          'subtitle': '"Jelaskan apa itu Artificial Intelligence?"',
          'prompt': 'Jelaskan konsep Artificial Intelligence secara menyeluruh dan mudah dipahami beserta contoh penerapannya di dunia nyata.',
          'tags': ['AI', 'Konsep', 'Dasar'],
        },
        {
          'id': 'auto_2',
          'category': 'Marketing & Konten',
          'title': 'Algoritma Medsos:',
          'subtitle': '"Bagaimana cara kerja algoritma medsos?"',
          'prompt': 'Bagaimana cara kerja algoritma media sosial terbaru (TikTok, Instagram, YouTube) untuk memaksimalkan jangkauan konten?',
          'tags': ['Sosmed', 'Algoritma', 'Marketing'],
        },
        {
          'id': 'auto_3',
          'category': 'Coding & Tech',
          'title': 'Komputasi Kuantum:',
          'subtitle': '"Jelaskan prinsip kuantum secara simpel"',
          'prompt': 'Jelaskan prinsip dasar komputasi kuantum dengan analogi kehidupan sehari-hari yang mudah dimengerti.',
          'tags': ['Kuantum', 'Fisika', 'Teknologi'],
        },
        {
          'id': 'auto_4',
          'category': 'Bisnis & Karir',
          'title': 'Otomatisasi Kerja:',
          'subtitle': '"Otomatiskan alur email & jadwal harian"',
          'prompt': 'Bagaimana cara menggunakan AI untuk mengotomatisasi pekerjaan rutin seperti membalas email dan menyusun jadwal harian?',
          'tags': ['Produktivitas', 'Email', 'Kerja'],
        },
        {
          'id': 'auto_5',
          'category': 'Coding & Tech',
          'title': 'Refaktor Kode:',
          'subtitle': '"Optimalkan & bersihkan kode software"',
          'prompt': 'Bantu saya meninjau, membersihkan, dan mengoptimalkan kode pemrograman ini agar lebih efisien dan mudah dipelihara.',
          'tags': ['Clean Code', 'Refactor', 'Programming'],
        },
        {
          'id': 'auto_6',
          'category': 'Bisnis & Karir',
          'title': 'Analisis Data:',
          'subtitle': '"Ekstrak insight dari dataset CSV"',
          'prompt': 'Bagaimana cara menganalisis dataset penjualan ini untuk mengekstrak tren bisnis, metrik kunci, dan peluang pertumbuhan?',
          'tags': ['Data', 'Analisis', 'Bisnis'],
        },
        {
          'id': 'auto_7',
          'category': 'Marketing & Konten',
          'title': 'Pemasaran Konten:',
          'subtitle': '"Buat 10 hook naskah video viral"',
          'prompt': 'Buat 10 hook dan naskah pembuka video pendek yang memikat dan berpotensi viral untuk promosi produk.',
          'tags': ['Video', 'Hooks', 'Viral'],
        },
        {
          'id': 'auto_8',
          'category': 'Marketing & Konten',
          'title': 'Optimasi SEO:',
          'subtitle': '"Temukan kata kunci peringkat teratas"',
          'prompt': 'Berikan rekomendasi kata kunci SEO dengan volume pencarian tinggi dan kompetisi rendah beserta strategi artikelnya.',
          'tags': ['SEO', 'Kata Kunci', 'Ranking'],
        },
        {
          'id': 'auto_9',
          'category': 'Bisnis & Karir',
          'title': 'Penyusun Resume:',
          'subtitle': '"Sesuaikan CV untuk posisi karir impian"',
          'prompt': 'Perbaiki dan poles resume CV saya dengan format ATS-friendly serta deskripsi pencapaian berbasis aksi dan angka.',
          'tags': ['CV', 'Karir', 'Resume'],
        },
        {
          'id': 'auto_10',
          'category': 'Bisnis & Karir',
          'title': 'Keuangan & Budget:',
          'subtitle': '"Susun anggaran bulanan cerdas 50/30/20"',
          'prompt': 'Bantu saya menyusun rencana keuangan bulanan dengan metode 50/30/20 yang disesuaikan untuk investasi dan dana darurat.',
          'tags': ['Keuangan', 'Budget', 'Investasi'],
        },
      ];
    } else {
      return [
        {
          'id': 'auto_1',
          'category': 'Idea & Creative',
          'title': 'Understanding of AI:',
          'subtitle': '"Tell me what Artificial Intelligence?"',
          'prompt': 'Explain Artificial Intelligence, how neural networks learn, and how AI is shaping industries today.',
          'tags': ['AI', 'Concepts', 'Basics'],
        },
        {
          'id': 'auto_2',
          'category': 'Marketing & Content',
          'title': 'Social Algorithms:',
          'subtitle': '"How do social media algorithms work?"',
          'prompt': 'How do modern social media recommendation algorithms rank and distribute content?',
          'tags': ['Social', 'Algorithms', 'Marketing'],
        },
        {
          'id': 'auto_3',
          'category': 'Coding & Tech',
          'title': 'Quantum Computing:',
          'subtitle': '"Explain quantum computing simply?"',
          'prompt': 'Explain quantum computing principles with easy daily analogies.',
          'tags': ['Quantum', 'Physics', 'Tech'],
        },
        {
          'id': 'auto_4',
          'category': 'Business & Career',
          'title': 'Smart Workflow:',
          'subtitle': '"Automate daily email workflows"',
          'prompt': 'How can I use AI to automate daily repetitive email tasks and scheduling?',
          'tags': ['Productivity', 'Email', 'Work'],
        },
        {
          'id': 'auto_5',
          'category': 'Coding & Tech',
          'title': 'Code Refactoring:',
          'subtitle': '"Optimize & clean software code"',
          'prompt': 'Help me optimize and refactor my codebase for peak performance and cleanliness.',
          'tags': ['Clean Code', 'Refactor', 'Programming'],
        },
        {
          'id': 'auto_6',
          'category': 'Business & Career',
          'title': 'Data Analytics:',
          'subtitle': '"Extract insights from data CSV"',
          'prompt': 'How to extract insights, metrics, and trends from sales datasets effectively?',
          'tags': ['Data', 'Analytics', 'Business'],
        },
        {
          'id': 'auto_7',
          'category': 'Marketing & Content',
          'title': 'Content Marketing:',
          'subtitle': '"Generate 10 viral video script hooks"',
          'prompt': 'Create 10 high-converting viral hooks and scripts for video marketing.',
          'tags': ['Video', 'Hooks', 'Viral'],
        },
        {
          'id': 'auto_8',
          'category': 'Marketing & Content',
          'title': 'SEO Optimization:',
          'subtitle': '"Find top rank keywords for SEO"',
          'prompt': 'Suggest high-intent, low-competition keywords for my target niche.',
          'tags': ['SEO', 'Keywords', 'Ranking'],
        },
        {
          'id': 'auto_9',
          'category': 'Business & Career',
          'title': 'Resume Builder:',
          'subtitle': '"Tailor my CV for top career roles"',
          'prompt': 'Review and polish my resume bullet points for high-impact achievements.',
          'tags': ['CV', 'Career', 'Resume'],
        },
        {
          'id': 'auto_10',
          'category': 'Business & Career',
          'title': 'Finance & Budget:',
          'subtitle': '"Create a smart 50/30/20 monthly budget"',
          'prompt': 'Build a personalized 50/30/20 monthly savings and investment blueprint.',
          'tags': ['Finance', 'Budget', 'Investment'],
        },
      ];
    }
  }

  /// Localized update tags
  static List<String> getUpdateTags() {
    final isId = _instance.isIndonesian;
    if (isId) {
      return [
        'Langkah Berani',
        'Pencapaian',
        'Pemberdayaan',
        'Fokus Penuh',
        'Potensi Tak Terbatas',
        'Keberanian',
        'Empati',
        'Pemenuhan',
        'Kekuatan Nyata',
        'Pertumbuhan',
        'Pola Pikir',
      ];
    } else {
      return [
        'Bold Move',
        'Achieve',
        'Empower',
        'Pure Focus',
        'Limitless Potential',
        'Courage',
        'Compassion',
        'Fulfill',
        'True Power',
        'Growth',
        'Mindset',
      ];
    }
  }

  /// Localized Trending Searches for Recently Chat Screen
  static List<Map<String, dynamic>> getTrendingSearches() {
    final isId = _instance.isIndonesian;
    if (isId) {
      return [
        {
          'id': 'trending_1',
          'title': 'Pemahaman AI:',
          'subtitle': '"Jelaskan apa itu Artificial Intelligence?"',
          'prompt': 'Jelaskan konsep Artificial Intelligence, bagaimana jaringan saraf belajar, dan bagaimana AI membentuk industri saat ini.',
          'imageAsset': 'assets/images/ai_trending.jpg',
          'authorName': 'John McCarthy',
          'authorAvatar': 'assets/images/john_mccarthy.jpg',
          'category': 'AI & Teknologi',
        },
        {
          'id': 'trending_2',
          'title': 'AI di Bidang Medis:',
          'subtitle': '"Transformasi diagnostik & perawatan presisi"',
          'prompt': 'Jelaskan bagaimana kecerdasan buatan merevolusi diagnostik perawatan kesehatan, pengobatan presisi, dan penelitian medis.',
          'imageAsset': 'assets/images/ai_medical.jpg',
          'authorName': 'Dr. Spesialis AI',
          'authorAvatar': 'assets/images/user_avatar.jpg',
          'category': 'AI Medis',
        },
      ];
    } else {
      return [
        {
          'id': 'trending_1',
          'title': 'Understanding of AI:',
          'subtitle': '"Tell me what Artificial Intelligence?"',
          'prompt': 'Explain Artificial Intelligence, how neural networks learn, and how AI is shaping industries today.',
          'imageAsset': 'assets/images/ai_trending.jpg',
          'authorName': 'John McCarthy',
          'authorAvatar': 'assets/images/john_mccarthy.jpg',
          'category': 'AI & Tech',
        },
        {
          'id': 'trending_2',
          'title': 'AI in Healthcare:',
          'subtitle': '"Revolutionizing diagnostics & precision care"',
          'prompt': 'Explain how AI is revolutionizing healthcare diagnostics, precision medicine, and medical research.',
          'imageAsset': 'assets/images/ai_medical.jpg',
          'authorName': 'Dr. AI Specialist',
          'authorAvatar': 'assets/images/user_avatar.jpg',
          'category': 'Medical AI',
        },
      ];
    }
  }

  /// Localized Trending Topics for Saved Chats Screen
  static List<Map<String, dynamic>> getTrendingTopics() {
    final isId = _instance.isIndonesian;
    if (isId) {
      return [
        {
          'id': 'trend_1',
          'title': 'AI di Bidang Medis',
          'category': 'AI Medis',
          'subtitle': 'Transformasi diagnostik, genomik, dan perawatan medis personal.',
          'imageAsset': 'assets/images/ai_medical.jpg',
          'prompt': 'Jelaskan bagaimana AI mentransformasi diagnostik kesehatan dan perawatan pasien secara personal.',
        },
        {
          'id': 'trend_2',
          'title': 'Robotika & Otomatisasi',
          'category': 'Robotika',
          'subtitle': 'Robot humanoid generasi terbaru dan manufaktur cerdas otonom.',
          'imageAsset': 'assets/images/ai_robotics.jpg',
          'prompt': 'Apa terobosan terbaru dalam robotika otonom dan otomatisasi AI industri?',
        },
        {
          'id': 'trend_3',
          'title': 'Visi Komputer & HUD',
          'category': 'AI Visual',
          'subtitle': 'Persepsi visual tertambah, kecerdasan spasial, dan visi waktu nyata.',
          'imageAsset': 'assets/images/ai_vision.jpg',
          'prompt': 'Bagaimana cara kerja visi komputer waktu nyata dan kecerdasan spasial pada perangkat AR/VR?',
        },
        {
          'id': 'trend_4',
          'title': 'Algoritma AI Neural',
          'category': 'Deep Learning',
          'subtitle': 'Transformator deep learning, penalaran multi-modal, dan arsitektur LLM.',
          'imageAsset': 'assets/images/ai_trending.jpg',
          'prompt': 'Bagaimana model transformator multi-modal memahami serta menghasilkan teks, gambar, dan suara secara bersamaan?',
        },
      ];
    } else {
      return [
        {
          'id': 'trend_1',
          'title': 'AI in Healthcare',
          'category': 'Medical AI',
          'subtitle': 'Revolutionizing diagnostics, genomics, and personalized medicine.',
          'imageAsset': 'assets/images/ai_medical.jpg',
          'prompt': 'Explain how AI is revolutionizing healthcare diagnostics and personalized patient care.',
        },
        {
          'id': 'trend_2',
          'title': 'Robotics & Automation',
          'category': 'Robotics',
          'subtitle': 'Next-generation humanoid robots and autonomous smart manufacturing.',
          'imageAsset': 'assets/images/ai_robotics.jpg',
          'prompt': 'What are the latest breakthroughs in autonomous robotics and industrial AI automation?',
        },
        {
          'id': 'trend_3',
          'title': 'Computer Vision & HUD',
          'category': 'Vision AI',
          'subtitle': 'Augmented visual perception, spatial intelligence, and real-time vision.',
          'imageAsset': 'assets/images/ai_vision.jpg',
          'prompt': 'How does real-time computer vision and spatial AI perception work in AR/VR headsets?',
        },
        {
          'id': 'trend_4',
          'title': 'Neural AI Algorithms',
          'category': 'Deep Learning',
          'subtitle': 'Deep learning transformers, multi-modal reasoning, and LLM architectures.',
          'imageAsset': 'assets/images/ai_trending.jpg',
          'prompt': 'How do multi-modal transformer models understand and generate text, vision, and audio simultaneously?',
        },
      ];
    }
  }
}
