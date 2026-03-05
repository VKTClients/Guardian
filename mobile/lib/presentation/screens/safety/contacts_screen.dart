import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  final List<_ContactData> _contacts = [
    _ContactData(
      name: 'Mom',
      phone: '+27 82 123 4567',
      relationship: 'Family',
      notifySms: true,
      notifyWhatsapp: true,
    ),
    _ContactData(
      name: 'Dad',
      phone: '+27 83 234 5678',
      relationship: 'Family',
      notifySms: true,
      notifyWhatsapp: true,
    ),
    _ContactData(
      name: 'Sarah',
      phone: '+27 84 345 6789',
      relationship: 'Friend',
      notifySms: true,
      notifyWhatsapp: false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text('Emergency Contacts'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showAddContactSheet,
          ),
        ],
      ),
      body: _contacts.isEmpty
          ? _EmptyState(onAdd: _showAddContactSheet)
          : ReorderableListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _contacts.length,
              onReorder: (oldIndex, newIndex) {
                setState(() {
                  if (newIndex > oldIndex) newIndex--;
                  final item = _contacts.removeAt(oldIndex);
                  _contacts.insert(newIndex, item);
                });
              },
              itemBuilder: (context, index) {
                final contact = _contacts[index];
                return _ContactCard(
                  key: ValueKey(contact.phone),
                  contact: contact,
                  priority: index + 1,
                  onEdit: () => _showEditContactSheet(index),
                  onDelete: () => _deleteContact(index),
                );
              },
            ),
      bottomNavigationBar: _contacts.isNotEmpty
          ? Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.white,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.grey200.withOpacity(0.5),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, size: 16, color: AppColors.grey500),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Drag contacts to reorder priority. First contact is notified first.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }

  void _showAddContactSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _ContactForm(
        onSave: (contact) {
          setState(() {
            _contacts.add(contact);
          });
          Navigator.pop(context);
        },
      ),
    );
  }

  void _showEditContactSheet(int index) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _ContactForm(
        contact: _contacts[index],
        onSave: (contact) {
          setState(() {
            _contacts[index] = contact;
          });
          Navigator.pop(context);
        },
      ),
    );
  }

  void _deleteContact(int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Contact'),
        content: Text('Remove ${_contacts[index].name} from emergency contacts?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                _contacts.removeAt(index);
              });
              Navigator.pop(context);
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class _ContactData {
  final String name;
  final String phone;
  final String relationship;
  final bool notifySms;
  final bool notifyWhatsapp;

  _ContactData({
    required this.name,
    required this.phone,
    required this.relationship,
    required this.notifySms,
    required this.notifyWhatsapp,
  });
}

class _ContactCard extends StatelessWidget {
  final _ContactData contact;
  final int priority;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ContactCard({
    super.key,
    required this.contact,
    required this.priority,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppColors.grey200.withOpacity(0.5),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Priority badge
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$priority',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Contact info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  contact.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  contact.phone,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (contact.notifySms)
                      _NotifyBadge(icon: Icons.sms, label: 'SMS'),
                    if (contact.notifySms && contact.notifyWhatsapp)
                      const SizedBox(width: 6),
                    if (contact.notifyWhatsapp)
                      _NotifyBadge(icon: Icons.chat, label: 'WhatsApp'),
                  ],
                ),
              ],
            ),
          ),
          // Actions
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 20),
            onPressed: onEdit,
            color: AppColors.grey500,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 20),
            onPressed: onDelete,
            color: AppColors.grey500,
          ),
          // Drag handle
          const Icon(Icons.drag_handle, color: AppColors.grey400),
        ],
      ),
    );
  }
}

class _NotifyBadge extends StatelessWidget {
  final IconData icon;
  final String label;

  const _NotifyBadge({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.grey100,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.grey600),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: AppColors.grey600),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;

  const _EmptyState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.grey100,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.people_outline,
                size: 40,
                color: AppColors.grey400,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No Emergency Contacts',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Add contacts who will be notified when you trigger a panic alert.',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('Add Contact'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContactForm extends StatefulWidget {
  final _ContactData? contact;
  final Function(_ContactData) onSave;

  const _ContactForm({this.contact, required this.onSave});

  @override
  State<_ContactForm> createState() => _ContactFormState();
}

class _ContactFormState extends State<_ContactForm> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  String _relationship = 'Family';
  bool _notifySms = true;
  bool _notifyWhatsapp = true;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.contact?.name);
    _phoneController = TextEditingController(text: widget.contact?.phone);
    if (widget.contact != null) {
      _relationship = widget.contact!.relationship;
      _notifySms = widget.contact!.notifySms;
      _notifyWhatsapp = widget.contact!.notifyWhatsapp;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.contact != null ? 'Edit Contact' : 'Add Contact',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Name',
              hintText: 'e.g. Mom',
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Phone Number',
              hintText: '+27 82 123 4567',
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _relationship,
            decoration: const InputDecoration(labelText: 'Relationship'),
            items: ['Family', 'Friend', 'Colleague', 'Other']
                .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                .toList(),
            onChanged: (value) => setState(() => _relationship = value!),
          ),
          const SizedBox(height: 16),
          Text(
            'Notify via',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          CheckboxListTile(
            title: const Text('SMS'),
            value: _notifySms,
            onChanged: (value) => setState(() => _notifySms = value!),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
          ),
          CheckboxListTile(
            title: const Text('WhatsApp'),
            value: _notifyWhatsapp,
            onChanged: (value) => setState(() => _notifyWhatsapp = value!),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                widget.onSave(_ContactData(
                  name: _nameController.text,
                  phone: _phoneController.text,
                  relationship: _relationship,
                  notifySms: _notifySms,
                  notifyWhatsapp: _notifyWhatsapp,
                ));
              },
              child: const Text('Save Contact'),
            ),
          ),
        ],
      ),
    );
  }
}
