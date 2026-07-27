import 'package:flutter/material.dart';
import 'package:nelo/widgets/content_card.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:nelo/widgets/sort_filter_bar.dart'; // Assuming SortFilterBar is part of the layout

class ListSkeleton extends StatelessWidget {
  final int itemCount;
  final String? title;
  final bool showSortFilterBar;

  const ListSkeleton({
    super.key,
    this.itemCount = 5,
    this.title,
    this.showSortFilterBar = true,
  });

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      enabled: true, // Always enabled for the skeleton
      child: ContentCard(
        title: title ?? 'Loading...', // Use provided title or a placeholder
        expandChild: true,
        child: Column(
          children: [
            Expanded(
              child: ListView.separated(
                shrinkWrap: false,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: itemCount,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  return const ListTile(
                    leading: Bone.circle(size: 48),
                    title: Bone.text(words: 3),
                    subtitle: Bone.text(words: 2),
                    trailing: Bone.icon(),
                  );
                },
              ),
            ),
            if (showSortFilterBar)
              SortFilterBar(
                onSortApplied: (selectedOption) {},
                onFilterApplied: (selectedOption) {},
              ),
          ],
        ),
      ),
    );
  }
}
