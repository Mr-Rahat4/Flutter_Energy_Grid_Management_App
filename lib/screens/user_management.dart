import 'package:flutter/material.dart';
import '../supabase/supabase_client.dart';

class UserManagement extends StatefulWidget {
  final List<Map<String, dynamic>> users;
  final List<Map<String, dynamic>> payments;
  final List<Map<String, dynamic>> availableNodes;

  const UserManagement({
    super.key,
    required this.users,
    required this.payments,
    this.availableNodes = const [],
  });

  @override
  State<UserManagement> createState() => _UserManagementState();
}

class _UserManagementState extends State<UserManagement> {
  final SupabaseService _supabaseService = SupabaseService();

  List<String> get _nodeNames {
    if (widget.availableNodes.isNotEmpty) {
      return widget.availableNodes.map((n) => n["name"] as String).toList();
    }
    return ["Dhaka Central Grid", "Ctg Solar Park"];
  }

  String _getRandomNode() {
    if (_nodeNames.isEmpty) return "Unknown";
    return _nodeNames[DateTime.now().microsecond % _nodeNames.length];
  }

  /// ➕ ADD USER
  Future<void> _addUser() async {
    TextEditingController nameCtrl = TextEditingController();
    TextEditingController emailCtrl = TextEditingController();
    TextEditingController roleCtrl = TextEditingController();
    String selectedNode = _nodeNames.isNotEmpty ? _nodeNames[0] : "";
    bool isActive = true;

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Add User"),
        content: SingleChildScrollView(
          child: StatefulBuilder(
            builder: (context, setDialogState) {
              return Column(
                children: [
                  _input(nameCtrl, "Name"),
                  _input(emailCtrl, "Email"),
                  _input(roleCtrl, "Role"),
                  
                  // Node Selection
                  if (_nodeNames.isNotEmpty)
                    DropdownButtonFormField<String>(
                      value: selectedNode,
                      decoration: const InputDecoration(labelText: "Connected Node", border: OutlineInputBorder()),
                      items: _nodeNames.map((node) {
                        return DropdownMenuItem(value: node, child: Text(node));
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setDialogState(() => selectedNode = val);
                      },
                    )
                  else
                     const Text("No nodes available. Add nodes first."),
                  
                  const SizedBox(height: 10),

                  SwitchListTile(
                    title: const Text("Active"),
                    value: isActive,
                    onChanged: (v) => setDialogState(() => isActive = v),
                  ),
                ],
              );
            }
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.isNotEmpty && emailCtrl.text.isNotEmpty) {
                try {
                  // Add to Supabase
                  final newUser = await _supabaseService.addUser(
                    name: nameCtrl.text,
                    email: emailCtrl.text,
                    role: roleCtrl.text,
                    active: isActive,
                    connectedNode: selectedNode,
                  );

                  // Add locally to reflect change immediately
                  setState(() {
                    widget.users.add(newUser);
                  });
                  
                  if (!mounted) return;
                  Navigator.pop(context);
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error adding user: $e")));
                }
              }
            },
            child: const Text("Add"),
          ),
        ],
      ),
    );
  }

  /// ✏️ EDIT USER
  Future<void> _editUser(int index) async {
    final user = widget.users[index];
    TextEditingController nameCtrl =
    TextEditingController(text: user["name"]);
    TextEditingController emailCtrl =
    TextEditingController(text: user["email"]);
    TextEditingController roleCtrl =
    TextEditingController(text: user["role"]);
    
    String selectedNode = user["connected_node"] ?? "";
    
    if (!_nodeNames.contains(selectedNode) && _nodeNames.isNotEmpty) {
      selectedNode = _nodeNames[0];
    } else if (_nodeNames.isEmpty) {
        selectedNode = "";
    }

    bool isActive = user["active"];

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Edit User"),
        content: SingleChildScrollView(
          child: StatefulBuilder(
            builder: (context, setDialogState) {
              return Column(
                children: [
                  _input(nameCtrl, "Name"),
                  _input(emailCtrl, "Email"),
                  _input(roleCtrl, "Role"),
                  
                  if (_nodeNames.isNotEmpty)
                    DropdownButtonFormField<String>(
                      value: selectedNode,
                      decoration: const InputDecoration(labelText: "Connected Node", border: OutlineInputBorder()),
                      items: _nodeNames.map((node) {
                        return DropdownMenuItem(value: node, child: Text(node));
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setDialogState(() => selectedNode = val);
                      },
                    )
                  else
                     const Text("No nodes available."),
                     
                  const SizedBox(height: 10),

                  SwitchListTile(
                    title: const Text("Active"),
                    value: isActive,
                    onChanged: (v) => setDialogState(() => isActive = v),
                  ),
                ],
              );
            }
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              try {
                // Update Supabase
                // Note: user['id'] might be null if it's a mock user not from DB
                if (user['id'] != null) {
                  await _supabaseService.updateUser(
                    userId: user['id'],
                    name: nameCtrl.text,
                    email: emailCtrl.text,
                    role: roleCtrl.text,
                    active: isActive,
                    connectedNode: selectedNode,
                  );
                }

                setState(() {
                  widget.users[index]["name"] = nameCtrl.text;
                  widget.users[index]["email"] = emailCtrl.text;
                  widget.users[index]["role"] = roleCtrl.text;
                  widget.users[index]["active"] = isActive;
                  widget.users[index]["connected_node"] = selectedNode;
                });
                
                if (!mounted) return;
                Navigator.pop(context);
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error updating user: $e")));
              }
            },
            child: const Text("Update"),
          ),
        ],
      ),
    );
  }

  /// 🗑 DELETE USER
  Future<void> _deleteUser(int index) async {
    final user = widget.users[index];
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete User"),
        content: Text("Delete ${user["name"]}?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              try {
                if (user['id'] != null) {
                  await _supabaseService.deleteUser(user['id']);
                }

                setState(() {
                  String delName = user["name"];
                  widget.users.removeAt(index);
                  // Remove related payments locally
                  widget.payments.removeWhere((p) => p["user"] == delName || p["user_name"] == delName);
                });
                
                if (!mounted) return;
                Navigator.pop(context);
              } catch (e) {
                 ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error deleting user: $e")));
              }
            },
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF4FBF9),
      appBar: AppBar(
        elevation: 0,
        title: const Text("User Management"),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(30),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text("${widget.users.length} Total Users",
                style: const TextStyle(color: Colors.white70)),
          ),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Colors.green, Colors.blue]),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: List.generate(
            widget.users.length,
                (index) => _userCard(widget.users[index], index),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.green,
        onPressed: _addUser,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _userCard(Map<String, dynamic> user, int index) {
    // Ensure the user has a connected node (assign one randomly if missing for display purposes)
    if (user["connected_node"] == null) {
      user["connected_node"] = _getRandomNode();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 12),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// NAME + STATUS
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(user["name"], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () async {
                  bool newStatus = !user["active"];
                  try {
                    if (user['id'] != null) {
                       await _supabaseService.updateUser(userId: user['id'], active: newStatus);
                    }
                    setState(() {
                       user["active"] = newStatus;
                    });
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error updating status: $e")));
                  }
                },
                child: Chip(
                  label: Text(user["active"] ? "Active" : "Inactive",
                      style: TextStyle(color: user["active"] ? Colors.green : Colors.red)),
                  backgroundColor: user["active"] ? Colors.green.shade50 : Colors.red.shade50,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          /// EMAIL
          Row(
            children: [
              const Icon(Icons.email, size: 16, color: Colors.grey),
              const SizedBox(width: 6),
              Text(user["email"]),
            ],
          ),
          const SizedBox(height: 6),
          /// ROLE
          Text("Role: ${user["role"]}"),
          const SizedBox(height: 6),
          /// CONNECTED NODE
          Row(
            children: [
              const Icon(Icons.device_hub, size: 16, color: Colors.blue),
              const SizedBox(width: 6),
              Text(
                "Node: ${user["connected_node"]}",
                style: const TextStyle(fontWeight: FontWeight.w500, color: Colors.blue),
              ),
            ],
          ),
          const Divider(height: 24),
          /// ACTIONS
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _editUser(index),
                  icon: const Icon(Icons.edit),
                  label: const Text("Edit"),
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                onPressed: () => _deleteUser(index),
                icon: const Icon(Icons.delete, color: Colors.red),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _input(TextEditingController c, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: c,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      ),
    );
  }
}
