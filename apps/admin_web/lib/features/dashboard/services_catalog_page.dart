import 'package:flutter/material.dart';
import 'package:home_service_core/home_service_core.dart';
import 'package:provider/provider.dart';

import '../../app/admin_session.dart';
import '../../app/admin_theme.dart';

class ServicesCatalogPage extends StatelessWidget {
  const ServicesCatalogPage({super.key});

  Future<void> _openServiceDialog(
    BuildContext context, {
    ServiceItem? existing,
  }) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final priceCtrl = TextEditingController(
      text: existing != null ? existing.fixedPrice.amount.toString() : '1000',
    );
    final durationCtrl = TextEditingController(
      text: existing != null ? existing.estimatedDurationMinutes.toString() : '60',
    );
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    var category = existing?.category ?? ServiceCategory.plumber;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Add Fixed-Price Service' : 'Edit Service'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Service Title'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<ServiceCategory>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    for (final c in ServiceCategory.values)
                      DropdownMenuItem(value: c, child: Text(c.displayLabel)),
                  ],
                  onChanged: (v) {
                    if (v != null) setModalState(() => category = v);
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Fixed Price (PKR)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: durationCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Duration (mins)',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(existing == null ? 'Add Service' : 'Save Changes'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && context.mounted) {
      final backend = context.read<AdminSessionController>().backend;
      try {
        final priceInt = int.tryParse(priceCtrl.text.trim()) ?? -1;
        final durationInt = int.tryParse(durationCtrl.text.trim()) ?? 0;

        if (existing == null) {
          await backend.services.createService(
            title: titleCtrl.text,
            category: category,
            fixedPrice: MoneyPkr.fromInt(priceInt),
            estimatedDurationMinutes: durationInt,
            description: descCtrl.text,
          );
        } else {
          await backend.services.updateService(
            existing.copyWith(
              title: titleCtrl.text.trim(),
              category: category,
              fixedPrice: MoneyPkr.fromInt(priceInt),
              estimatedDurationMinutes: durationInt,
              description: descCtrl.text.trim(),
            ),
          );
        }
      } on DomainException catch (err) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(err.message)),
          );
        }
      }
    }

    titleCtrl.dispose();
    priceCtrl.dispose();
    durationCtrl.dispose();
    descCtrl.dispose();
  }

  Future<void> _toggleActive(BuildContext context, ServiceItem service) async {
    try {
      await context.read<AdminSessionController>().backend.services.updateService(
            service.copyWith(isActive: !service.isActive),
          );
    } on DomainException catch (err) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err.message)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final backend = context.read<AdminSessionController>().backend;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Fixed-Price Service Catalog',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AdminColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Customers see exact fixed PKR rates set here — no bargaining.',
                      style: TextStyle(color: AdminColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: () => _openServiceDialog(context),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add Service'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: StreamBuilder<List<ServiceItem>>(
              stream: backend.services.watchServices(activeOnly: false),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items = snapshot.data!;
                return ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final service = items[index];
                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 8,
                        ),
                        title: Wrap(
                          spacing: 10,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              service.title,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            Chip(
                              label: Text(service.category.displayLabel),
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '${service.fixedPrice.formatted} · ${service.estimatedDurationMinutes} mins · ${service.description}',
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Switch(
                              value: service.isActive,
                              onChanged: (_) => _toggleActive(context, service),
                            ),
                            IconButton(
                              tooltip: 'Edit service',
                              onPressed: () =>
                                  _openServiceDialog(context, existing: service),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
