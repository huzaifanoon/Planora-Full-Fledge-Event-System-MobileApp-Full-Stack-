import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';

import '../../config/app_colors.dart';
import '../../models/vendor_model.dart';
import '../../providers/vendors_provider.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/vendor_card.dart';

class VendorsTab extends ConsumerStatefulWidget {
  const VendorsTab({super.key});

  @override
  ConsumerState<VendorsTab> createState() => _VendorsTabState();
}

class _VendorsTabState extends ConsumerState<VendorsTab> {
  final TextEditingController _searchController = TextEditingController();
  VendorCategory? _selectedCategory;
  String? _selectedCity;
  String _searchQuery = '';

  static const List<String> _cities = [
    'All Cities',
    'Karachi',
    'Lahore',
    'Islamabad',
    'Rawalpindi',
    'Peshawar',
    'Multan',
    'Other',
  ];

  static const List<(String, VendorCategory?)> _categoryFilters = [
    ('All', null),
    ('Venue', VendorCategory.venue),
    ('Catering', VendorCategory.catering),
    ('Photography', VendorCategory.photography),
    ('Decoration', VendorCategory.decoration),
    ('Music', VendorCategory.music),
    ('Transport', VendorCategory.transport),
    ('Mehndi', VendorCategory.mehendi),
    ('Makeup', VendorCategory.makeup),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filters = (
      category: _selectedCategory?.name,
      city: _selectedCity == null || _selectedCity == 'All Cities'
          ? null
          : _selectedCity,
    );
    final vendorsAsync = ref.watch(vendorsProvider(filters));

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.backgroundDark, AppColors.backgroundCard],
          ),
        ),
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                sliver: SliverToBoxAdapter(child: _header(context)),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverToBoxAdapter(child: _filters(context)),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                sliver: vendorsAsync.when(
                  loading: () => _loadingGrid(),
                  error: (error, stackTrace) => SliverToBoxAdapter(
                    child: _emptyState(
                      icon: Icons.error_outline_rounded,
                      title: 'Could not load vendors',
                      subtitle: 'Please check your connection and try again.',
                    ),
                  ),
                  data: (vendors) {
                    final filtered = vendors.where((vendor) {
                      final query = _searchQuery.toLowerCase();
                      return query.isEmpty ||
                          vendor.name.toLowerCase().contains(query) ||
                          vendor.description.toLowerCase().contains(query) ||
                          vendor.services.any(
                            (service) => service.toLowerCase().contains(query),
                          );
                    }).toList();

                    if (filtered.isEmpty) {
                      return SliverToBoxAdapter(
                        child: _emptyState(
                          icon: Icons.storefront_outlined,
                          title: 'No vendors found',
                          subtitle:
                              'Try another city, category, or search keyword.',
                        ),
                      );
                    }

                    return SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 430,
                            mainAxisSpacing: 16,
                            crossAxisSpacing: 16,
                            mainAxisExtent: 230,
                          ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        return VendorCard(vendor: filtered[index])
                            .animate()
                            .fadeIn(duration: 250.ms)
                            .slideY(begin: 0.04);
                      }, childCount: filtered.length),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Vendor Marketplace',
          style: Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 6),
        Text(
          'Find trusted venues, caterers, artists and event professionals.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _searchController,
          onChanged: (value) => setState(() => _searchQuery = value.trim()),
          decoration: const InputDecoration(
            hintText: 'Search vendors, services, or packages',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
      ],
    );
  }

  Widget _filters(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemBuilder: (context, index) {
              final filter = _categoryFilters[index];
              final selected = _selectedCategory == filter.$2;
              return ChoiceChip(
                selected: selected,
                label: Text(filter.$1),
                selectedColor: AppColors.primaryTeal.withValues(alpha: 0.24),
                backgroundColor: AppColors.glassWhite,
                side: BorderSide(
                  color: selected
                      ? AppColors.primaryTealLight
                      : const Color(0x33FFFFFF),
                ),
                onSelected: (_) =>
                    setState(() => _selectedCategory = filter.$2),
              );
            },
            separatorBuilder: (context, index) => const SizedBox(width: 10),
            itemCount: _categoryFilters.length,
          ),
        ),
        const SizedBox(height: 14),
        GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          borderRadius: 16,
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedCity ?? 'All Cities',
              isExpanded: true,
              dropdownColor: AppColors.backgroundCard,
              icon: const Icon(Icons.keyboard_arrow_down_rounded),
              items: _cities
                  .map(
                    (city) => DropdownMenuItem(value: city, child: Text(city)),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _selectedCity = value),
            ),
          ),
        ),
      ],
    );
  }

  Widget _loadingGrid() {
    return SliverGrid(
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 430,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        mainAxisExtent: 230,
      ),
      delegate: SliverChildBuilderDelegate((context, index) {
        return Shimmer.fromColors(
          baseColor: AppColors.glassWhite,
          highlightColor: Colors.white.withValues(alpha: 0.18),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.glassWhite,
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        );
      }, childCount: 6),
    );
  }

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return GlassCard(
      child: Column(
        children: [
          Icon(icon, color: AppColors.primaryTealLight, size: 46),
          const SizedBox(height: 14),
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}
