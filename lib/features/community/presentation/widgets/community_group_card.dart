import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/conversation_view.dart';
import '../../../../shared/widgets/responsive_layout.dart';
import '../../data/group_api.dart';

class CommunityGroupCard extends StatelessWidget {
  const CommunityGroupCard({
    super.key,
    required this.group,
    required this.onTap,
  });
  final CommunityGroup group;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final private = group.visibility == GroupVisibility.privateGroup;
    final color = private ? const Color(0xFF6750A4) : AppColors.primary;
    final label =
        group.joined
            ? 'Mở nhóm chat'
            : group.invited
            ? 'Xem lời mời'
            : 'Khám phá nhóm';
    return Semantics(
      button: true,
      label: '${group.name}, ${group.memberCount} thành viên, $label',
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    ConversationAvatar(
                      name: group.name,
                      foreground: color,
                      background: color.withValues(alpha: .10),
                      radius: 25,
                      icon:
                          private
                              ? Icons.lock_outline_rounded
                              : Icons.groups_rounded,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            group.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            private ? 'Nhóm riêng tư' : 'Cộng đồng công khai',
                            style: TextStyle(
                              fontSize: 12,
                              color: color,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  group.description.isEmpty
                      ? 'Cùng hẹn lịch chơi và trò chuyện với những người bạn mới.'
                      : group.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    height: 1.45,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    _Meta(
                      icon: Icons.people_outline,
                      text: '${group.memberCount} thành viên',
                    ),
                    if (group.region.isNotEmpty)
                      _Meta(
                        icon: Icons.location_on_outlined,
                        text: group.region,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (group.owner)
                      const StatusPill(
                        label: 'Chủ nhóm',
                        tone: StatusTone.brand,
                      )
                    else if (group.joined)
                      const StatusPill(
                        label: 'Đã tham gia',
                        tone: StatusTone.success,
                      )
                    else if (group.invited)
                      const StatusPill(
                        label: 'Được mời',
                        tone: StatusTone.warning,
                      ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        label,
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: color,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.arrow_forward_rounded, size: 16, color: color),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 15, color: AppColors.textSecondary),
      const SizedBox(width: 4),
      Flexible(
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ),
    ],
  );
}
