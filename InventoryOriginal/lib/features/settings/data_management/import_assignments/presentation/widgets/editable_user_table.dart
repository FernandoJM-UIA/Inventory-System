import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/import_state.dart';
import '../providers/import_controller.dart';

class EditableUserTable extends ConsumerWidget {
  final List<ImportItem<ParsingUser>> users;
  final List<ImportItem<ParsingCategory>> categories; // Just for context if needed

  const EditableUserTable({
    super.key,
    required this.users,
    required this.categories,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Show only new users or all? Probably all is safer, but focus on New ones often.
    // Let's show all but highlight new ones.
    
    return ListView.builder(
      itemCount: users.length + categories.length + 2, // Headers
      itemBuilder: (context, index) {
        // Sections Section
        if (index == 0) return const Padding(padding: EdgeInsets.all(8), child: Text("Categories Found", style: TextStyle(fontWeight: FontWeight.bold)));
        
        if (index <= categories.length) {
          final category = categories[index - 1];
          return ListTile(
            leading: Icon(Icons.category, color: category.isNew ? Colors.green : Colors.grey),
            title: Text(category.data.name),
            subtitle: category.isNew ? const Text("New Category") : const Text("Existing Category"),
          );
        }
        
        // Users Section
        int userIndex = index - categories.length - 2;
        if (userIndex == -1) return const Padding(padding: EdgeInsets.all(8), child: Text("Users Found", style: TextStyle(fontWeight: FontWeight.bold)));

        final user = users[userIndex];
        bool hasError = user.errorMessages.isNotEmpty;
        
        return Card(
           margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            shape: RoundedRectangleBorder(
             side: BorderSide(
               color: hasError ? Colors.red : Colors.transparent,
               width: 2
             ),
             borderRadius: BorderRadius.circular(8)
           ),
           child: ExpansionTile(
              title: Text("${user.data.firstName} ${user.data.lastName}".trim().isEmpty ? "Unknown Name" : "${user.data.firstName} ${user.data.lastName}"),
             subtitle: Text(user.isNew ? "New User (Requires Email)" : "Existing User"),
             leading: CircleAvatar(
               backgroundColor: user.isNew ? Colors.orange : Colors.blue,
               child: Icon(user.isNew ? Icons.person_add : Icons.person, color: Colors.white),
             ),
             children: [
               Padding(
                 padding: const EdgeInsets.all(16.0),
                 child: Column(
                   children: [
                     TextFormField(
                       initialValue: user.data.firstName,
                       decoration: const InputDecoration(labelText: 'First Name'),
                       enabled: user.isNew, 
                       onChanged: (val) {
                          if (user.isNew) {
                            ref.read(importControllerProvider.notifier).updateUser(user.id, user.data.copyWith(firstName: val));
                          }
                       },
                     ),
                     if (user.isNew)
                       Padding(
                         padding: const EdgeInsets.only(top: 8.0),
                         child: TextFormField(
                           initialValue: user.data.lastName,
                           decoration: const InputDecoration(labelText: 'Last Name'),
                           onChanged: (val) {
                              ref.read(importControllerProvider.notifier).updateUser(user.id, user.data.copyWith(lastName: val));
                           },
                         ),
                       ),
                     Padding(
                       padding: const EdgeInsets.only(top: 8.0),
                       child: TextFormField(
                         initialValue: user.data.email,
                         decoration: const InputDecoration(labelText: 'Email (Required for New)'),
                         onChanged: (val) {
                            ref.read(importControllerProvider.notifier).updateUser(user.id, user.data.copyWith(email: val));
                         },
                       ),
                     ),
                      if (user.errorMessages.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(user.errorMessages.join(", "), style: const TextStyle(color: Colors.red)),
                        ),
                   ],
                 ),
               )
             ],
           ),
        );
      },
    );
  }
}
