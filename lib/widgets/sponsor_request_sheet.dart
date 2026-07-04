import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../config/app_colors.dart';
import '../models/event_model.dart';
import '../models/sponsor_company_model.dart';
import '../models/sponsor_request_model.dart';
import '../providers/auth_provider.dart';
import '../utils/validators.dart';

/// Bottom sheet for organizers to request sponsorship from admin-listed companies.
void showSponsorRequestSheet(
  BuildContext context,
  WidgetRef ref, {
  EventModel? preselectedEvent,
  VoidCallback? onSubmitted,
}) {
  final formKey = GlobalKey<FormState>();
  final amountController = TextEditingController();
  final messageController = TextEditingController();

  String? selectedEventId = preselectedEvent?.id;
  String? selectedEventTitle = preselectedEvent?.title;
  String? selectedCompanyId;
  SponsorCompanyModel? selectedCompany;
  bool isCreating = false;

  final user = ref.read(currentUserProvider).value;
  if (user == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Please sign in to request sponsorship.')),
    );
    return;
  }

  final eventsStream = ref.read(firestoreServiceProvider).getOrganizerEvents(user.id);
  final companiesStream = ref.read(firestoreServiceProvider).getSponsorCompanies();

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(sheetContext).viewInsets.bottom),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
              decoration: BoxDecoration(
                color: AppColors.backgroundDark.withValues(alpha: 0.95),
                border: const Border(top: BorderSide(color: AppColors.glassWhite, width: 1.5)),
              ),
              child: StatefulBuilder(
                builder: (context, setSheetState) {
                  return Form(
                    key: formKey,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Request Sponsorship',
                            style: GoogleFonts.outfit(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Select an admin-verified sponsor company and your event.',
                            style: GoogleFonts.inter(color: Colors.white54, fontSize: 11),
                          ),
                          const SizedBox(height: 20),
                          StreamBuilder<List<EventModel>>(
                            stream: eventsStream,
                            builder: (context, snapshot) {
                              if (snapshot.connectionState == ConnectionState.waiting &&
                                  !snapshot.hasData) {
                                return const LinearProgressIndicator(
                                  color: AppColors.primaryTealLight,
                                );
                              }
                              final events = snapshot.data ?? [];
                              if (events.isEmpty) {
                                return Text(
                                  'Create an event first before requesting sponsorship.',
                                  style: GoogleFonts.inter(color: Colors.white60),
                                );
                              }
                              return DropdownButtonFormField<String>(
                                value: selectedEventId,
                                dropdownColor: AppColors.backgroundCard,
                                decoration: const InputDecoration(
                                  labelText: 'Select Event',
                                  prefixIcon: Icon(Icons.event_note_rounded),
                                ),
                                items: events
                                    .map(
                                      (e) => DropdownMenuItem(
                                        value: e.id,
                                        child: Text(
                                          e.title,
                                          style: GoogleFonts.inter(color: Colors.white),
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) {
                                  final event = events.firstWhere((e) => e.id == val);
                                  setSheetState(() {
                                    selectedEventId = val;
                                    selectedEventTitle = event.title;
                                  });
                                },
                                validator: (val) =>
                                    val == null ? 'Please select an event' : null,
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          StreamBuilder<List<SponsorCompanyModel>>(
                            stream: companiesStream,
                            builder: (context, snapshot) {
                              if (snapshot.connectionState == ConnectionState.waiting &&
                                  !snapshot.hasData) {
                                return const LinearProgressIndicator(
                                  color: AppColors.primaryTealLight,
                                );
                              }
                              final companies = (snapshot.data ?? [])
                                  .where((c) => c.isActive)
                                  .toList();
                              if (companies.isEmpty) {
                                return Text(
                                  'No sponsor companies available yet. Ask admin to add companies.',
                                  style: GoogleFonts.inter(color: Colors.amber, fontSize: 12),
                                );
                              }
                              return DropdownButtonFormField<String>(
                                value: selectedCompanyId,
                                dropdownColor: AppColors.backgroundCard,
                                decoration: const InputDecoration(
                                  labelText: 'Sponsor Company',
                                  prefixIcon: Icon(Icons.business_rounded),
                                ),
                                items: companies
                                    .map(
                                      (c) => DropdownMenuItem(
                                        value: c.id,
                                        child: Text(
                                          '${c.name} (${c.tier})',
                                          style: GoogleFonts.inter(color: Colors.white),
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) {
                                  final company =
                                      companies.firstWhere((c) => c.id == val);
                                  setSheetState(() {
                                    selectedCompanyId = val;
                                    selectedCompany = company;
                                  });
                                },
                                validator: (val) =>
                                    val == null ? 'Please select a company' : null,
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: amountController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Requested Amount (PKR)',
                              prefixIcon: Icon(Icons.monetization_on_outlined),
                            ),
                            validator: Validators.validatePrice,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: messageController,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Pitch Message',
                              alignLabelWithHint: true,
                            ),
                            validator: (val) =>
                                Validators.validateRequired(val, 'Pitch message'),
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton(
                            onPressed: isCreating
                                ? null
                                : () async {
                                    if (!formKey.currentState!.validate() ||
                                        selectedEventId == null ||
                                        selectedCompany == null) {
                                      return;
                                    }
                                    setSheetState(() => isCreating = true);
                                    try {
                                      final company = selectedCompany!;
                                      final req = SponsorRequestModel(
                                        id: '',
                                        organizerId: user.id,
                                        organizerName: user.name,
                                        eventId: selectedEventId!,
                                        eventTitle: selectedEventTitle ?? '',
                                        sponsorCompanyId: company.id,
                                        companyName: company.name,
                                        companyEmail: company.contactEmail.isNotEmpty
                                            ? company.contactEmail
                                            : 'contact@${company.name.toLowerCase().replaceAll(' ', '')}.com',
                                        requestedAmount: double.parse(
                                          amountController.text.trim(),
                                        ),
                                        message: messageController.text.trim(),
                                        status: SponsorRequestStatus.pending,
                                        createdAt: DateTime.now(),
                                      );

                                      await ref
                                          .read(firestoreServiceProvider)
                                          .createSponsorRequest(req);
                                      if (context.mounted) Navigator.pop(context);
                                      onSubmitted?.call();
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Sponsorship request submitted for admin review.',
                                            ),
                                          ),
                                        );
                                      }
                                    } catch (e) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text('Failed: $e')),
                                        );
                                      }
                                    } finally {
                                      setSheetState(() => isCreating = false);
                                    }
                                  },
                            child: isCreating
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Submit Request'),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
    },
  );
}
