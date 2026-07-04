import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../config/app_colors.dart';
import '../../models/sponsor_company_model.dart';
import '../../models/sponsor_request_model.dart';
import '../../providers/auth_provider.dart';

class AdminSponsorsTab extends ConsumerStatefulWidget {
  const AdminSponsorsTab({super.key});

  @override
  ConsumerState<AdminSponsorsTab> createState() => _AdminSponsorsTabState();
}

class _AdminSponsorsTabState extends ConsumerState<AdminSponsorsTab>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late final Stream<List<SponsorCompanyModel>> _companiesStream;
  late final Stream<List<SponsorRequestModel>> _requestsStream;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    final firestore = ref.read(firestoreServiceProvider);
    _companiesStream = firestore.getSponsorCompanies();
    _requestsStream = firestore.getAllSponsorRequests();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showSponsorDialog([SponsorCompanyModel? company]) {
    final nameController = TextEditingController(text: company?.name ?? '');
    final logoController = TextEditingController(text: company?.logoUrl ?? '');
    final webController = TextEditingController(text: company?.website ?? '');
    final emailController = TextEditingController(text: company?.contactEmail ?? '');
    final tierController = TextEditingController(text: company?.tier ?? 'Gold');
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.backgroundCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.glassWhite),
          ),
          title: Text(
            company == null ? 'Add Sponsor Company' : 'Edit Sponsor Company',
            style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white),
          ),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Company Name'),
                    validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: logoController,
                    decoration: const InputDecoration(labelText: 'Logo Image URL'),
                    validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: webController,
                    decoration: const InputDecoration(labelText: 'Website Link'),
                    validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: emailController,
                    decoration: const InputDecoration(labelText: 'Contact Email'),
                    validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: tierController,
                    decoration: const InputDecoration(
                      labelText: 'Sponsorship Tier (Gold/Silver/Bronze)',
                    ),
                    validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryTeal),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;

                final sponsor = SponsorCompanyModel(
                  id: company?.id ?? '',
                  name: nameController.text.trim(),
                  logoUrl: logoController.text.trim(),
                  website: webController.text.trim(),
                  tier: tierController.text.trim(),
                  isActive: company?.isActive ?? true,
                  addedAt: company?.addedAt ?? DateTime.now(),
                  contactEmail: emailController.text.trim(),
                );

                try {
                  final firestore = ref.read(firestoreServiceProvider);
                  await firestore.addSponsorCompany(sponsor);

                  final admin = ref.read(currentUserProvider).value;
                  await firestore.logAdminActivity(
                    company == null ? 'added_sponsor' : 'updated_sponsor',
                    'sponsor',
                    sponsor.name,
                    admin?.id ?? '',
                  );

                  if (context.mounted) Navigator.pop(context);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Sponsor company saved successfully!')),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: $e')),
                    );
                  }
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteSponsor(SponsorCompanyModel sponsor) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.backgroundCard,
        title: const Text('Delete Sponsor'),
        content: Text('Are you sure you want to delete ${sponsor.name}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondaryBrick),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final firestore = ref.read(firestoreServiceProvider);
        await firestore.deleteSponsorCompany(sponsor.id);

        final admin = ref.read(currentUserProvider).value;
        await firestore.logAdminActivity(
          'deleted_sponsor',
          'sponsor',
          sponsor.name,
          admin?.id ?? '',
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Sponsor company deleted.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to delete: $e')),
          );
        }
      }
    }
  }

  Future<void> _reviewRequest(SponsorRequestModel req, SponsorRequestStatus status) async {
    try {
      await ref.read(firestoreServiceProvider).updateSponsorRequestStatus(req.id, status);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              status == SponsorRequestStatus.accepted
                  ? 'Sponsorship request approved.'
                  : 'Sponsorship request declined.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: _tabController.index == 0
          ? FloatingActionButton(
              backgroundColor: AppColors.primaryTeal,
              onPressed: () => _showSponsorDialog(),
              child: const Icon(Icons.add, color: Colors.white),
            )
          : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sponsors Management',
                  style: GoogleFonts.outfit(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Manage sponsor companies and review organizer requests',
                  style: GoogleFonts.inter(color: Colors.white38, fontSize: 11),
                ),
              ],
            ),
          ),
          TabBar(
            controller: _tabController,
            onTap: (_) => setState(() {}),
            indicatorColor: AppColors.primaryTealLight,
            labelColor: AppColors.primaryTealLight,
            unselectedLabelColor: Colors.white54,
            tabs: const [
              Tab(text: 'Companies'),
              Tab(text: 'Requests'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildCompaniesTab(),
                _buildRequestsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompaniesTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: StreamBuilder<List<SponsorCompanyModel>>(
            stream: _companiesStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.primaryTealLight),
                );
              }
              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'Error: ${snapshot.error}',
                    style: const TextStyle(color: Colors.red),
                  ),
                );
              }
              final list = snapshot.data ?? [];
              if (list.isEmpty) {
                return Center(
                  child: Text(
                    'No sponsors registered yet. Click + to add.',
                    style: GoogleFonts.inter(color: Colors.white38, fontSize: 12),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 80),
                itemCount: list.length,
                itemBuilder: (context, index) => _buildSponsorCard(list[index]),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildRequestsTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: StreamBuilder<List<SponsorRequestModel>>(
            stream: _requestsStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.primaryTealLight),
                );
              }
              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'Error: ${snapshot.error}',
                    style: const TextStyle(color: Colors.red),
                  ),
                );
              }
              final list = snapshot.data ?? [];
              if (list.isEmpty) {
                return Center(
                  child: Text(
                    'No sponsorship requests yet.',
                    style: GoogleFonts.inter(color: Colors.white38, fontSize: 12),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                itemCount: list.length,
                itemBuilder: (context, index) => _buildRequestCard(list[index]),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSponsorCard(SponsorCompanyModel item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.glassWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundImage: item.logoUrl.isNotEmpty ? NetworkImage(item.logoUrl) : null,
                  backgroundColor: Colors.white10,
                  child: item.logoUrl.isEmpty
                      ? const Icon(Icons.business_rounded, color: Colors.white70)
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.name,
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.amber.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              item.tier.toUpperCase(),
                              style: const TextStyle(
                                color: Colors.amberAccent,
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.website,
                        style: GoogleFonts.inter(color: Colors.white54, fontSize: 10),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: item.isActive,
                  activeThumbColor: AppColors.primaryTealLight,
                  onChanged: (val) async {
                    try {
                      await ref
                          .read(firestoreServiceProvider)
                          .updateSponsorCompany(item.id, {'isActive': val});
                    } catch (_) {}
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, color: Colors.white38, size: 18),
                  onPressed: () => _showSponsorDialog(item),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 18),
                  onPressed: () => _deleteSponsor(item),
                ),
              ],
            ),
    );
  }

  Widget _buildRequestCard(SponsorRequestModel req) {
    final statusColor = switch (req.status) {
      SponsorRequestStatus.accepted => Colors.tealAccent,
      SponsorRequestStatus.declined => Colors.redAccent,
      SponsorRequestStatus.pending => Colors.amber,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.glassWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  req.companyName,
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  req.status.name.toUpperCase(),
                  style: TextStyle(color: statusColor, fontSize: 9, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text('Event: ${req.eventTitle}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
          Text(
            'Organizer: ${req.organizerName}',
            style: const TextStyle(color: Colors.white54, fontSize: 11),
          ),
          Text(
            'Amount: PKR ${NumberFormat.decimalPattern().format(req.requestedAmount)}',
            style: const TextStyle(color: AppColors.primaryTealLight, fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            req.message,
            style: const TextStyle(color: Colors.white60, fontSize: 11, height: 1.4),
          ),
          if (req.status == SponsorRequestStatus.pending) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _reviewRequest(req, SponsorRequestStatus.declined),
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent),
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _reviewRequest(req, SponsorRequestStatus.accepted),
                    child: const Text('Approve'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
