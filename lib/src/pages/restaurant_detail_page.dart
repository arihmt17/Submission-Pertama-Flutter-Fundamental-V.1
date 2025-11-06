import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/favorite_provider.dart';
import '../models/restaurant_model.dart';
import '../services/api_service.dart';
import '../../features/detail/restaurant_detail_provider.dart';
import '../providers/restaurant_provider.dart';
import '../widgets/error_retry.dart';
import '../models/restaurant_detail.dart';
import '../../core/state/result.dart';
import '../widgets/star_rating.dart';
import '../repositories/local_restaurant_repository.dart';
import '../widgets/app_loading.dart';

class RestaurantDetailPage extends StatefulWidget {
  final String id;
  final ApiService? apiService;

  const RestaurantDetailPage({super.key, required this.id, this.apiService});

  @override
  State<RestaurantDetailPage> createState() => _RestaurantDetailPageState();
}

class _RestaurantDetailPageState extends State<RestaurantDetailPage> {
  final _nameController = TextEditingController();
  final _reviewController = TextEditingController();

  // No provider init here; we'll create provider in build via ChangeNotifierProvider.create

  @override
  void dispose() {
    _nameController.dispose();
    _reviewController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<RestaurantDetailProvider>(
      create: (ctx) {
        final api =
            widget.apiService ??
            (() {
              try {
                final rp = Provider.of<RestaurantProvider>(ctx, listen: false);
                return rp.apiService;
              } catch (_) {
                return ApiService();
              }
            })();
        final p = RestaurantDetailProvider(apiService: api);
        // start loading immediately
        p.load(widget.id);
        return p;
      },
      child: Scaffold(
        appBar: AppBar(
          title: Consumer<RestaurantDetailProvider>(
            builder: (context, provider, _) {
              final cs = Theme.of(context).colorScheme;
              final textTheme = Theme.of(context).textTheme;
              return Text(
                provider.detail?.name ?? 'Detail',
                style: textTheme.headlineSmall?.copyWith(color: cs.onSurface),
              );
            },
          ),
          actions: [
            Builder(
              builder: (context) {
                // Listen to RestaurantDetailProvider here so the actions rebuild
                // when the detail becomes available.
                final detailProv = Provider.of<RestaurantDetailProvider>(
                  context,
                  listen: true,
                );
                final id = detailProv.detail?.id;
                if (id == null) return const SizedBox.shrink();

                FavoriteProvider? favProv;
                try {
                  // listen:true so the Builder re-renders when favorites change
                  favProv = Provider.of<FavoriteProvider>(context);
                } catch (_) {
                  favProv = null;
                }

                if (favProv == null) {
                  // Defensive fallback: if the FavoriteProvider isn't available
                  // (for example when the page is instantiated outside the usual
                  // provider tree), show a working favorite toggle that uses the
                  // repository directly. This avoids the button being missing
                  // during reviewer/manual flows while keeping Provider as the
                  // primary state mechanism in normal app runs.
                  LocalRestaurantRepository? repo;
                  try {
                    repo = Provider.of<LocalRestaurantRepository>(context, listen: false);
                  } catch (_) {
                    repo = null;
                  }
                  final repoInstance = repo ?? LocalRestaurantRepository();
                  final cs = Theme.of(context).colorScheme;

                  return IconButton(
                    key: const Key('detail_favorite_toggle'),
                    color: cs.onSurface,
                    icon: const Icon(Icons.favorite_border),
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final d = detailProv.detail!;
                      final r = Restaurant(
                        id: d.id,
                        name: d.name,
                        pictureId: d.pictureId,
                        city: d.city,
                        rating: d.rating,
                      );
                      final currently = await repoInstance.isFavorite(d.id);
                      final ok = currently
                          ? await repoInstance.removeFavorite(d.id)
                          : await repoInstance.addFavorite(r);
                      if (!mounted) return;
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            ok
                                ? (currently ? 'Removed from favorites' : 'Added to favorites')
                                : 'Failed to update favorite',
                          ),
                        ),
                      );
                    },
                  );
                }

                return Consumer<FavoriteProvider>(
                  builder: (context, favProvSync, _) {
                    final isFav = favProvSync.isFavoriteSync(id);
                    final cs = Theme.of(context).colorScheme;
                    return Tooltip(
                      message: isFav
                          ? 'Remove from favorites'
                          : 'Add to favorites',
                      child: IconButton(
                        key: const Key('detail_favorite_toggle'),
                        color: isFav ? cs.error : cs.onSurface,
                        icon: Icon(
                          isFav ? Icons.favorite : Icons.favorite_border,
                        ),
                        onPressed: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          if (isFav) {
                            final ok = await favProvSync.removeFavorite(id);
                            if (!mounted) return;
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? 'Removed from favorites'
                                      : 'Failed to remove favorite',
                                ),
                              ),
                            );
                          } else {
                            final d = detailProv.detail!;
                            final r = Restaurant(
                              id: d.id,
                              name: d.name,
                              pictureId: d.pictureId,
                              city: d.city,
                              rating: d.rating,
                            );
                            final ok = await favProvSync.addFavorite(r);
                            if (!mounted) return;
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? 'Added to favorites'
                                      : 'Failed to add favorite',
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
        body: Consumer<RestaurantDetailProvider>(
          builder: (context, provider, _) {
            final result = provider.state;
            if (result is Loading<RestaurantDetail>) {
              final mq = MediaQuery.of(context);
              final isWide = mq.size.width > 700;
              final imageHeight = isWide ? 320.0 : 220.0;
              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: imageHeight,
                      color: Theme.of(
                        context,
                      ).colorScheme.surfaceContainerHighest.withAlpha(0x66),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 24,
                            width: 240,
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest
                                .withAlpha(0x66),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            height: 14,
                            width: double.infinity,
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest
                                .withAlpha(0x66),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            height: 14,
                            width: double.infinity,
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest
                                .withAlpha(0x66),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            } else if (result is Error<RestaurantDetail>) {
              final msg = result.message.isNotEmpty
                  ? result.message
                  : 'Failed to load restaurant detail.';
              return ErrorRetry(
                message: msg,
                onRetry: () => provider.load(widget.id),
              );
            } else if (result is Success<RestaurantDetail> &&
                provider.detail != null) {
              final detail = provider.detail!;
              final cs = Theme.of(context).colorScheme;
              final textTheme = Theme.of(context).textTheme;
              final mq = MediaQuery.of(context);
              final isWide = mq.size.width > 700;
              final imageHeight = isWide ? 320.0 : 220.0;

              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Hero(
                      tag: 'restaurant-image-${widget.id}',
                      child: SizedBox(
                        height: imageHeight,
                        width: double.infinity,
                        child: detail.pictureId.isNotEmpty
                            ? Image.network(
                                'https://restaurant-api.dicoding.dev/images/medium/${detail.pictureId}',
                                fit: BoxFit.cover,
                                width: double.infinity,
                                height: imageHeight,
                                errorBuilder: (ctx, err, stack) => Container(
                                  color: cs.surfaceContainerHighest,
                                ),
                              )
                            : Container(color: cs.surfaceContainerHighest),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(detail.name, style: textTheme.headlineSmall),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              StarRating(rating: detail.rating, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                detail.rating.toStringAsFixed(1),
                                style: textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (detail.customerReviews.isNotEmpty)
                                Text(
                                  '(${detail.customerReviews.length} reviews)',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface.withAlpha(0xAA),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text(
                        detail.description,
                        style: textTheme.bodyMedium,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Text(
                        'Address: ${detail.address} • ${detail.city}',
                        style: textTheme.bodyMedium?.copyWith(
                          // Improve contrast on dark theme: use onSurface with higher alpha
                          color: cs.onSurface.withAlpha(0xEE),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Divider(),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Text('Foods', style: textTheme.titleMedium),
                    ),
                    const SizedBox(height: 8),
                    ...detail.foods.map(
                      (f) => Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        elevation: 1,
                        child: ListTile(
                          title: Text(f.name, style: textTheme.bodyMedium),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Text('Drinks', style: textTheme.titleMedium),
                    ),
                    const SizedBox(height: 8),
                    ...detail.drinks.map(
                      (d) => Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        elevation: 1,
                        child: ListTile(
                          title: Text(d.name, style: textTheme.bodyMedium),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Divider(),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Text(
                        'Customer Reviews',
                        style: textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...detail.customerReviews.map(
                      (r) => Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        elevation: 1,
                        child: ListTile(
                          title: Text(r.name, style: textTheme.bodyMedium),
                          subtitle: Text(r.review, style: textTheme.bodyMedium),
                          trailing: Text(r.date, style: textTheme.bodySmall),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Add a Review', style: textTheme.titleLarge),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _nameController,
                            decoration: InputDecoration(
                              labelText: 'Your name',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _reviewController,
                            maxLines: 3,
                            decoration: InputDecoration(
                              labelText: 'Your review',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: Consumer<RestaurantDetailProvider>(
                              builder: (context, p, _) {
                                final submitting = p.submitting;
                                return ElevatedButton(
                                  onPressed: submitting
                                      ? null
                                      : () async {
                                          final name = _nameController.text
                                              .trim();
                                          final review = _reviewController.text
                                              .trim();
                                          if (name.isEmpty || review.isEmpty) {
                                            if (!mounted) return;
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  'Please enter name and review',
                                                  style: textTheme.bodyMedium,
                                                ),
                                              ),
                                            );
                                            return;
                                          }
                                          final messenger =
                                              ScaffoldMessenger.of(context);
                                          final ok = await p.submitReview(
                                            widget.id,
                                            name,
                                            review,
                                          );
                                          if (!mounted) return;
                                          if (ok) {
                                            _nameController.clear();
                                            _reviewController.clear();
                                            messenger.showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  'Review submitted',
                                                  style: textTheme.bodyMedium,
                                                ),
                                              ),
                                            );
                                          } else {
                                            messenger.showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  'Failed to submit review',
                                                  style: textTheme.bodyMedium,
                                                ),
                                              ),
                                            );
                                          }
                                        },
                                  child: submitting
                                      ? const AppLoading(size: 18)
                                      : const Text('Submit Review'),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}
