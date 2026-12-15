import 'package:flutter/material.dart';

import 'product_thumbnail.dart';

class ImageCarousel extends StatefulWidget {
  const ImageCarousel({
    super.key,
    required this.imageUrls,
    required this.stock,
  });

  final List<String> imageUrls;
  final int stock;

  @override
  State<ImageCarousel> createState() => _ImageCarouselState();
}

class _ImageCarouselState extends State<ImageCarousel> {
  late final PageController _controller;
  final _page = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    _controller = PageController();
  }

  @override
  void dispose() {
    _controller.dispose();
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: PageView.builder(
              controller: _controller,
              itemCount: widget.imageUrls.length,
              onPageChanged: (index) => _page.value = index,
              itemBuilder: (context, index) => ProductThumbnail(
                url: widget.imageUrls[index],
                fit: BoxFit.contain,
              ),
            ),
          ),
          if (widget.stock <= 10)
            PositionedDirectional(
              start: 12,
              top: 12,
              child: _StockBadge(stock: widget.stock),
            ),
          if (widget.imageUrls.length > 1)
            Positioned(
              bottom: 12,
              left: 12,
              right: 12,
              child: IgnorePointer(
                child: ValueListenableBuilder<int>(
                  valueListenable: _page,
                  builder: (context, page, child) =>
                      _PageDots(page: page, total: widget.imageUrls.length),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StockBadge extends StatelessWidget {
  const _StockBadge({required this.stock});

  final int stock;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final soldOut = stock == 0;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: soldOut ? colors.errorContainer : colors.tertiaryContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Text(
          soldOut ? 'Out of stock' : 'Low stock',
          style: theme.textTheme.labelLarge?.copyWith(
            color: soldOut
                ? colors.onErrorContainer
                : colors.onTertiaryContainer,
          ),
        ),
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.page, required this.total});

  final int page;
  final int total;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // Center a maximum of seven indicators around the current image.
    final start = (page - 3).clamp(0, total > 7 ? total - 7 : 0);
    final end = (start + 7).clamp(0, total);
    return Semantics(
      label: 'Image ${page + 1} of $total',
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var index = start; index < end; index++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: index == page
                            ? colors.primary
                            : colors.outlineVariant,
                        shape: BoxShape.circle,
                      ),
                      child: const SizedBox.square(dimension: 8),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
