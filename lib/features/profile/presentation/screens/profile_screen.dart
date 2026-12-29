import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:app_dat_san_master/app/routes/app_routes.dart';
import 'package:app_dat_san_master/app/theme/app_colors.dart';
import 'package:app_dat_san_master/core/constants/app_assets.dart';
import 'package:app_dat_san_master/core/errors/api_exception.dart';
import 'package:app_dat_san_master/features/assistant/presentation/widgets/assistant_panel.dart';
import 'package:app_dat_san_master/features/booking/presentation/providers/booking_history_provider.dart';
import 'package:app_dat_san_master/features/notification/presentation/screens/notification_screen.dart';
import 'package:app_dat_san_master/features/owner/presentation/screens/owner_auth_screen.dart';
import 'package:app_dat_san_master/features/profile/data/models/user.dart';
import 'package:app_dat_san_master/features/profile/presentation/providers/user_provider.dart';
import 'package:app_dat_san_master/features/social/presentation/social_screen.dart';
import 'package:app_dat_san_master/shared/widgets/app_state_view.dart';
import 'package:app_dat_san_master/shared/widgets/responsive_layout.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  User? currentUser;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    final userProvider = context.read<UserProvider>();
    await userProvider.fetchProfileUsers();
    if (!mounted) return;
    setState(() {
      currentUser = userProvider.profileUser;
      _isLoading = false;
    });
  }

  Future<void> _logout() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    await context.read<UserProvider>().logout();
    navigator.pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
    messenger.showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            Icon(Icons.logout_rounded, color: Colors.white, size: 18),
            SizedBox(width: 10),
            Text('Đăng xuất thành công'),
          ],
        ),
        backgroundColor: AppColors.primaryDark,
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Thông tin người dùng')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : currentUser == null
              ? AppErrorView(
                  message:
                      context.read<UserProvider>().errorMessage ??
                      'Không tải được thông tin tài khoản.',
                  onRetry: _loadProfile,
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
                  child: ResponsiveCenter(
                    maxWidth: 740,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [AppColors.primaryDeep, AppColors.primary],
                            ),
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: AppColors.cardShadow,
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.7),
                                    width: 2,
                                  ),
                                ),
                                child: const CircleAvatar(
                                  radius: 34,
                                  backgroundImage: AssetImage(
                                    AppAssets.avatarPlaceholder,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      currentUser!.fullName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.mail_outline_rounded,
                                          color: Colors.white.withValues(alpha: 0.8),
                                          size: 15,
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            currentUser!.email,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: Colors.white.withValues(
                                                alpha: 0.9,
                                              ),
                                              fontSize: 13.5,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.phone_outlined,
                                          color: Colors.white.withValues(alpha: 0.8),
                                          size: 15,
                                        ),
                                        const SizedBox(width: 6),
                                        Flexible(
                                          child: Text(
                                            currentUser!.phone,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: Colors.white.withValues(
                                                alpha: 0.9,
                                              ),
                                              fontSize: 13.5,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (currentUser!.skillLevel != null ||
                                        (currentUser!.preferredHand ?? '')
                                            .isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(
                                            alpha: 0.18,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: Text(
                                          [
                                            if (currentUser!.skillLevel != null)
                                              'DUPR ${currentUser!.skillLevel!.toStringAsFixed(1)}',
                                            if ((currentUser!.preferredHand ?? '')
                                                .isNotEmpty)
                                              currentUser!.preferredHand!,
                                          ].join(' · '),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        SurfaceCard(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(
                            children: [
                              ProfileMenuItem(
                                icon: Icons.person_outline_rounded,
                                text: 'Thông tin cá nhân',
                                onTap: _openEditProfileDialog,
                              ),
                              const Divider(indent: 56),
                              ProfileMenuItem(
                                icon: Icons.lock_reset_rounded,
                                text: 'Đổi mật khẩu',
                                onTap: _openChangePasswordDialog,
                              ),
                              const Divider(indent: 56),
                              ProfileMenuItem(
                                icon: Icons.mail_outline_rounded,
                                text: 'Hộp thư',
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const SocialScreen(),
                                  ),
                                ),
                              ),
                              const Divider(indent: 56),
                              ProfileMenuItem(
                                icon: Icons.people_outline_rounded,
                                text: 'Danh sách bạn bè',
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const SocialScreen(),
                                  ),
                                ),
                              ),
                              const Divider(indent: 56),
                              ProfileMenuItem(
                                icon: Icons.workspace_premium_outlined,
                                text: 'Thành viên sân',
                                onTap: _openMembershipDialog,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        SurfaceCard(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(
                            children: [
                              ProfileMenuItem(
                                icon: Icons.notifications_none_rounded,
                                text: 'Quản lý thông báo',
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const NotificationScreen(),
                                  ),
                                ),
                              ),
                              const Divider(indent: 56),
                              ProfileMenuItem(
                                icon: Icons.support_agent_rounded,
                                text: 'Liên hệ hỗ trợ',
                                onTap: () => AssistantPanel.open(context),
                              ),
                              const Divider(indent: 56),
                              ProfileMenuItem(
                                icon: Icons.admin_panel_settings_outlined,
                                text: 'Cổng Quản Trị Chủ Sân',
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const OwnerAuthScreen(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        OutlinedButton.icon(
                          onPressed: _logout,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error,
                            backgroundColor: AppColors.errorSoft.withValues(
                              alpha: 0.55,
                            ),
                            side: const BorderSide(color: Color(0xFFFCA5A5)),
                            minimumSize: const Size(0, 50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.logout_rounded, size: 19),
                          label: const Text(
                            'Đăng xuất',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }

  Future<void> _openMembershipDialog() async {
    final historyProvider = context.read<BookingHistoryProvider>();
    if (historyProvider.featuredBooked.isEmpty) {
      await historyProvider.fetchBooked();
    }
    if (!mounted) return;

    final list = historyProvider.featuredBooked;
    final activeCount = list.where((raw) {
      if (raw is! Map) return false;
      final st = (raw['bookingStatus']?.toString() ?? 'CONFIRMED').toUpperCase();
      return st != 'CANCELLED' && st != 'EXPIRED';
    }).length;
    final paidCount = list.where((raw) => raw is Map && raw['canReview'] == true).length;

    final (String tier, String perk) = activeCount >= 20
        ? ('Hạng Bạch Kim', 'Ưu tiên giữ sân giờ vàng & miễn phí đổi lịch.')
        : activeCount >= 10
            ? ('Hạng Vàng', 'Tích luỹ ưu đãi sân và giải đấu mini cộng đồng.')
            : activeCount >= 3
                ? ('Hạng Bạc', 'Thành viên tích cực tại hệ thống SportGo.')
                : ('Hạng Đồng', 'Đặt thêm sân để thăng hạng Bạc (từ 3 lượt).');

    final user = currentUser;
    await showDialog<void>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.workspace_premium_outlined, color: AppColors.primary),
            SizedBox(width: 8),
            Text('Hạng thành viên SportGo'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StatusPill(label: tier, tone: StatusTone.brand),
            const SizedBox(height: 10),
            Text(
              perk,
              style: const TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
            ),
            const Divider(height: 22),
            Text('Tổng lượt đặt hợp lệ: $activeCount lượt',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('Đơn đã thanh toán online: $paidCount đơn'),
            if (user?.skillLevel != null) ...[
              const SizedBox(height: 4),
              Text('Trình độ DUPR: ${user!.skillLevel!.toStringAsFixed(1)}'),
            ],
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dlgCtx),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  Future<void> _openEditProfileDialog() async {
    final user = currentUser;
    if (user == null) return;
    final nameCtrl = TextEditingController(text: user.fullName);
    final phoneCtrl = TextEditingController(text: user.phone);
    final addrCtrl = TextEditingController(text: user.diaChi);
    final bioCtrl = TextEditingController(text: user.bio ?? '');
    double skillLevel = (user.skillLevel ?? 3.0).clamp(2.0, 5.0);
    String preferredHand =
        (user.preferredHand == 'Tay trái') ? 'Tay trái' : 'Tay phải';

    final ok = await showDialog<bool>(
      context: context,
      builder: (dlgCtx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Text('Cập nhật hồ sơ & Trình độ'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Họ và tên',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Số điện thoại',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: addrCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Địa chỉ',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Trình độ DUPR / Self-Rating: ${skillLevel.toStringAsFixed(1)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Slider(
                  value: skillLevel,
                  min: 2.0,
                  max: 5.0,
                  divisions: 30,
                  label: skillLevel.toStringAsFixed(1),
                  onChanged: (v) => setDlgState(() => skillLevel = v),
                ),
                DropdownButtonFormField<String>(
                  value: preferredHand,
                  decoration: const InputDecoration(
                    labelText: 'Tay thuận',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Tay phải', child: Text('Tay phải')),
                    DropdownMenuItem(value: 'Tay trái', child: Text('Tay trái')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDlgState(() => preferredHand = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: bioCtrl,
                  maxLines: 2,
                  maxLength: 300,
                  decoration: const InputDecoration(
                    labelText: 'Giới thiệu bản thân (tuỳ chọn)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dlgCtx, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dlgCtx, true),
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await context.read<UserProvider>().updateProfile(
        fullName: nameCtrl.text.trim(),
        phone: phoneCtrl.text.trim(),
        diaChi: addrCtrl.text.trim(),
        skillLevel: double.parse(skillLevel.toStringAsFixed(1)),
        preferredHand: preferredHand,
        bio: bioCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() => currentUser = context.read<UserProvider>().profileUser);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cập nhật thông tin thành công!'),
          backgroundColor: AppColors.primaryDark,
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.error),
      );
    }
  }

  Future<void> _openChangePasswordDialog() async {
    final curCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        title: const Text('Đổi mật khẩu'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: curCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Mật khẩu hiện tại',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: newCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Mật khẩu mới (tối thiểu 6 ký tự)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dlgCtx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dlgCtx, true),
            child: const Text('Cập nhật'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await context.read<UserProvider>().changePassword(
        currentPassword: curCtrl.text,
        newPassword: newCtrl.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đổi mật khẩu thành công!'),
          backgroundColor: AppColors.primaryDark,
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.error),
      );
    }
  }
}

class ProfileMenuItem extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  const ProfileMenuItem({
    super.key,
    required this.icon,
    required this.text,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: AppColors.primaryDark, size: 20),
      ),
      title: Text(
        text,
        style: const TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        size: 20,
        color: AppColors.textMuted,
      ),
      onTap: onTap ?? () {},
    );
  }
}
