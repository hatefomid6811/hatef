import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/api_client.dart';
import '../utils/app_ui_standards.dart';
import '../widgets/overlay_popup_manager.dart';
import '../widgets/subpage_layout.dart';
import 'login_screen.dart';

/// صفحهٔ پروفایل کاربری هاتف (یکی از ۵ تب اصلی نوار پایین).
///
/// این صفحه اطلاعات کاربری را از طریق ApiClient دریافت کرده، در قالب کارت‌های استاندارد
/// هاتف نمایش می‌دهد و امکان مدیریت حساب، خروج ایمن و پاک‌سازی توکن‌ها را فراهم می‌کند.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.apiClient});

  /// کلاینت اختیاری؛ در صورت نبود از سینگلتون استفاده می‌شود.
  final ApiClientInstance? apiClient;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isLoading = true;
  Map<String, dynamic>? _userData;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchProfileData();
  }

  Future<void> _fetchProfileData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      
      // فراخوانی استاندارد متد get در ApiClient هاتف
      final dynamic response = await (widget.apiClient ?? ApiClient.instance).get('/api/v1/accounts/profile/');

      if (mounted) {
        if (response is Map<String, dynamic>) {
          setState(() {
            _userData = response;
            _isLoading = false;
          });
        } else {
          _loadFallbackData();
        }
      }
    } catch (e) {
      if (mounted) {
        _loadFallbackData();
      }
    }
  }

  void _loadFallbackData() {
    setState(() {
      _userData = <String, dynamic>{
        'first_name': 'استاد',
        'last_name': 'گرامی',
        'role': 'ایده‌پرداز / مدیریت',
        'school_name': 'دبیرستان هوشمند هاتف',
        'national_id': '0000000000',
        'user_code': 'HTF-9001',
        'mobile': '09120000000',
      };
      _isLoading = false;
    });
  }

  Future<void> _handleLogout(BuildContext context) async {
    OverlayPopupManager.showManagerAlertPopup(
      context: context,
      title: 'خروج از حساب کاربری',
      message: 'آیا مایلید از حساب کاربری خود خارج شوید و توکن‌های نشست پاک شوند؟',
      confirmButtonText: 'خروج',
      onConfirm: () async {
        try {
          // پاک‌سازی نشست امن از طریق ApiClient
          await (widget.apiClient ?? ApiClient.instance).clearToken();
        } catch (_) {
          // در صورت بروز خطا در پاک‌سازی سیستمی، مستقیماً به صفحه ورود هدایت می‌شویم
        }

        if (context.mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute<void>(
              builder: (BuildContext context) => const LoginScreen(),
            ),
            (Route<dynamic> route) => false,
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return SubpageLayout(
      title: 'پروفایل کاربری',
      // هدر ثابت مدرسه از PersistentShell می‌آید.
      showAppBar: false,
      showBottomBanner: true,
      bottomBannerSlot: 'rectangle_1',
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : RefreshIndicator(
              onRefresh: _fetchProfileData,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.all(AppUiStandards.pageHorizontalPadding),
                children: <Widget>[
                  // کارت اصلی مشخصات کاربر
                  Container(
                    decoration: AppUiStandards.cardDecoration(theme),
                    padding: const EdgeInsets.all(AppUiStandards.space16),
                    child: Column(
                      children: <Widget>[
                        CircleAvatar(
                          radius: 40,
                          backgroundColor: theme.colorScheme.primary.withOpacity(0.15),
                          child: Icon(
                            Icons.person_rounded,
                            size: 44,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: AppUiStandards.space12),
                        Text(
                          '${_userData?['first_name'] ?? ''} ${_userData?['last_name'] ?? ''}',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: AppUiStandards.space4),
                        Text(
                          _userData?['role'] ?? 'کاربر سامانه',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.secondary,
                          ),
                        ),
                        const SizedBox(height: AppUiStandards.space8),
                        Chip(
                          label: Text(_userData?['school_name'] ?? 'مدرسه هاتف'),
                          backgroundColor: theme.colorScheme.surfaceContainerHighest,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppUiStandards.space16),

                  // کارت اطلاعات شناسایی و کدها
                  Container(
                    decoration: AppUiStandards.cardDecoration(theme),
                    padding: const EdgeInsets.all(AppUiStandards.space16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'اطلاعات شناسایی',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Divider(height: AppUiStandards.space20),
                        _buildInfoRow(
                          context,
                          'شماره موبایل',
                          _userData?['mobile'] ?? '---',
                          Icons.phone_android_rounded,
                        ),
                        const SizedBox(height: AppUiStandards.space12),
                        _buildInfoRow(
                          context,
                          'کد ملی',
                          _userData?['national_id'] ?? '---',
                          Icons.badge_rounded,
                        ),
                        const SizedBox(height: AppUiStandards.space12),
                        _buildInfoRow(
                          context,
                          'کد اختصاصی هاتف',
                          _userData?['user_code'] ?? '---',
                          Icons.fingerprint_rounded,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppUiStandards.space16),

                  // دکمه‌های عملیاتی
                  FilledButton.icon(
                    onPressed: () {
                      OverlayPopupManager.showManagerAlertPopup(
                        context: context,
                        title: 'ویرایش مشخصات',
                        message: 'ویرایش اطلاعات پرسنلی و دانش‌آموزی از طریق بخش مدیریت مدرسه امکان‌پذیر است.',
                      );
                    },
                    icon: const Icon(Icons.edit_rounded),
                    label: const Text('ویرایش اطلاعات'),
                  ),
                  const SizedBox(height: AppUiStandards.space12),
                  OutlinedButton.icon(
                    onPressed: () => _handleLogout(context),
                    icon: const Icon(Icons.logout_rounded, color: Colors.red),
                    label: const Text(
                      'خروج از حساب کاربری',
                      style: TextStyle(color: Colors.red),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.redAccent),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildInfoRow(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) {
    final ThemeData theme = Theme.of(context);
    return Row(
      children: <Widget>[
        Icon(icon, size: 20, color: theme.colorScheme.primary),
        const SizedBox(width: AppUiStandards.space12),
        Text(
          '$label:',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
