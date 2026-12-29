import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../data/group_api.dart';
import 'community_group_card.dart';

/// Home entry stays visible even while a section is empty or temporarily unavailable.
class CommunityHighlights extends StatelessWidget {
  const CommunityHighlights({
    super.key,
    required this.groups,
    required this.scope,
    required this.onGroup,
    required this.onDiscover,
    required this.onFriends,
    this.onRetry,
    this.loading = false,
    this.error,
  });
  final List<CommunityGroup> groups;
  final GroupScope scope;
  final ValueChanged<CommunityGroup> onGroup;
  final VoidCallback onDiscover, onFriends;
  final VoidCallback? onRetry;
  final bool loading;
  final String? error;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            colors: [AppColors.primaryDeep, AppColors.primary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.forum_rounded,
                  color: AppColors.pickleLime,
                  size: 18,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'KẾT NỐI CÙNG SPORTGO',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'Nhóm chat cộng đồng',
              style: TextStyle(
                color: Colors.white,
                fontSize: 23,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Tìm hội chơi hợp gu. Cùng trò chuyện, cùng ra sân.',
              style: TextStyle(color: Colors.white70, height: 1.5),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: onDiscover,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primaryDeep,
                  ),
                  icon: const Icon(Icons.explore_outlined, size: 18),
                  label: const Text('Khám phá nhóm'),
                ),
                OutlinedButton.icon(
                  onPressed: onFriends,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white54),
                  ),
                  icon: const Icon(Icons.person_add_alt_outlined, size: 18),
                  label: const Text('Tìm bạn chơi'),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      Text(
        scope == GroupScope.mine
            ? 'Tiếp tục trò chuyện trong nhóm của bạn'
            : 'Gặp gỡ cộng đồng người chơi',
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
      const SizedBox(height: 12),
      if (loading)
        const LinearProgressIndicator(minHeight: 2)
      else if (error != null)
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(error!),
            TextButton(onPressed: onRetry, child: const Text('Thử lại')),
          ],
        )
      else if (groups.isEmpty)
        const Text(
          'Chưa có nhóm để hiển thị. Khám phá cộng đồng hoặc tạo nhóm chơi của riêng bạn.',
          style: TextStyle(color: AppColors.textSecondary, height: 1.5),
        )
      else
        LayoutBuilder(
          builder: (context, box) {
            final cards = groups.take(3).toList();
            if (box.maxWidth >= 760) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    if (i > 0) const SizedBox(width: 12),
                    Expanded(
                      child: CommunityGroupCard(
                        group: cards[i],
                        onTap: () => onGroup(cards[i]),
                      ),
                    ),
                  ],
                ],
              );
            }
            return SizedBox(
              height: 280 + MediaQuery.textScalerOf(context).scale(40),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: cards.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder:
                    (_, i) => Align(
                      alignment: Alignment.topCenter,
                      child: SizedBox(
                        width: box.maxWidth < 300 ? box.maxWidth : 300,
                        child: CommunityGroupCard(
                          group: cards[i],
                          onTap: () => onGroup(cards[i]),
                        ),
                      ),
                    ),
              ),
            );
          },
        ),
    ],
  );
}
