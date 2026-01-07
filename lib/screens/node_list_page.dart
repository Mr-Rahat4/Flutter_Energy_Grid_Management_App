import 'package:flutter/material.dart';
import '../supabase/supabase_client.dart';

class NodeListPage extends StatefulWidget {
  final SupabaseService supabaseService; // Pass from parent
  final Function(int)? onActiveNodeChange;
  final List<Map<String, dynamic>>? initialNodes;

  const NodeListPage({
    super.key,
    required this.supabaseService,
    this.onActiveNodeChange,
    this.initialNodes,
  });

  @override
  State<NodeListPage> createState() => _NodeListPageState();
}

class _NodeListPageState extends State<NodeListPage> {
  late SupabaseService supabaseService;
  
  // Initialize with 2 mock nodes for display if DB is empty
  List<Map<String, dynamic>> nodes = [
    {
      "id": "1",
      "name": "Dhaka Central Grid",
      "location": "Dhaka",
      "capacity": 500,
      "active": true
    },
    {
      "id": "2",
      "name": "Ctg Solar Park",
      "location": "Chittagong",
      "capacity": 150,
      "active": false
    }
  ];
  
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    supabaseService = widget.supabaseService; // Use parent service
    
    if (widget.initialNodes != null && widget.initialNodes!.isNotEmpty) {
      nodes = List.from(widget.initialNodes!);
    }
    
    _fetchNodes();
  }

  /// Fetch nodes from Supabase
  Future<void> _fetchNodes() async {
    setState(() => isLoading = true);
    try {
      final fetchedNodes = await supabaseService.fetchNodes();
      setState(() {
        // If DB has data, use it. Otherwise keep the mock nodes.
        if (fetchedNodes.isNotEmpty) {
          nodes = fetchedNodes;
        }
        isLoading = false;
      });
      _updateActiveNodes();
    } catch (e) {
      setState(() => isLoading = false);
      // Don't show error snackbar if we are just falling back to mock data
      if (nodes.isEmpty) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Failed to load nodes: $e")));
      }
    }
  }

  /// Notify parent about active nodes
  void _updateActiveNodes() {
    final activeCount = nodes.where((n) => n["active"] == true).length;
    widget.onActiveNodeChange?.call(activeCount);
  }

  bool _isMockNode(dynamic id) {
    return id.toString().length < 10;
  }

  /// Add or edit a node
  Future<void> _openNodeDialog({Map<String, dynamic>? node}) async {
    final nameController = TextEditingController(text: node?["name"] ?? "");
    final locationController =
    TextEditingController(text: node?["location"] ?? "");
    final capacityController =
    TextEditingController(text: node?["capacity"]?.toString() ?? "");
    bool active = node?["active"] ?? true;

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(node == null ? "Add Node" : "Edit Node"),
        content: SingleChildScrollView(
          child: Column(
            children: [
              TextField(
                decoration: const InputDecoration(labelText: "Node Name"),
                controller: nameController,
              ),
              const SizedBox(height: 8),
              TextField(
                decoration: const InputDecoration(labelText: "Location"),
                controller: locationController,
              ),
              const SizedBox(height: 8),
              TextField(
                decoration:
                const InputDecoration(labelText: "Capacity (MW)"),
                keyboardType: TextInputType.number,
                controller: capacityController,
              ),
              const SizedBox(height: 10),
              StatefulBuilder(
                builder: (context, setStateDialog) {
                  return SwitchListTile(
                    title: const Text("Active"),
                    value: active,
                    onChanged: (v) => setStateDialog(() => active = v),
                  );
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.isEmpty) return;

              if (node == null) {
                // Add node
                try {
                   await supabaseService.addNode(
                    name: nameController.text,
                    location: locationController.text,
                    capacity: int.tryParse(capacityController.text) ?? 0,
                    active: active,
                  );
                  _fetchNodes();
                } catch(e) {
                   // Fallback to mock add
                   setState(() {
                     nodes.add({
                       "id": "${nodes.length + 100}", // temporary mock id
                       "name": nameController.text,
                       "location": locationController.text,
                       "capacity": int.tryParse(capacityController.text) ?? 0,
                       "active": active,
                     });
                   });
                   _updateActiveNodes();
                }
              } else {
                // Update node
                if (_isMockNode(node['id'])) {
                  // Mock update
                  setState(() {
                    final index = nodes.indexWhere((n) => n['id'] == node['id']);
                    if (index != -1) {
                      nodes[index] = {
                        ...nodes[index],
                        'name': nameController.text,
                        'location': locationController.text,
                        'capacity': int.tryParse(capacityController.text) ?? 0,
                        'active': active,
                      };
                    }
                  });
                  _updateActiveNodes();
                } else {
                  // Real update
                  await supabaseService.updateNode(
                    nodeId: node['id'],
                    name: nameController.text,
                    location: locationController.text,
                    capacity: int.tryParse(capacityController.text) ?? 0,
                    active: active,
                  );
                  _fetchNodes();
                }
              }

              Navigator.pop(context);
            },
            child: Text(node == null ? "Add" : "Update"),
          ),
        ],
      ),
    );
  }

  /// Delete node
  Future<void> _deleteNode(Map<String, dynamic> node) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete Node"),
        content: Text("Are you sure you want to delete '${node['name']}'?"),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      if (_isMockNode(node['id'])) {
        setState(() {
          nodes.removeWhere((n) => n['id'] == node['id']);
        });
        _updateActiveNodes();
      } else {
        await supabaseService.deleteNode(node['id']);
        _fetchNodes();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    int activeNodes = nodes.where((n) => n["active"] == true).length;

    return WillPopScope(
      onWillPop: () async {
        Navigator.pop(context, nodes);
        return false;
      },
      child: Scaffold(
        backgroundColor: const Color(0xffF4FBF9),
        appBar: AppBar(
          elevation: 0,
          title: const Text("Energy Nodes"),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(30),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                "$activeNodes Active Nodes",
                style: const TextStyle(color: Colors.white70),
              ),
            ),
          ),
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [Colors.green, Colors.blue]),
            ),
          ),
        ),
        body: isLoading
            ? const Center(child: CircularProgressIndicator())
            : nodes.isEmpty
            ? const Center(child: Text("No nodes available"))
            : SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: nodes.map((n) => _nodeCard(n)).toList(),
          ),
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: Colors.green,
          onPressed: () => _openNodeDialog(),
          child: const Icon(Icons.add),
        ),
      ),
    );
  }

  Widget _nodeCard(Map<String, dynamic> node) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 12)
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(node["name"],
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold)),
              Switch(
                value: node["active"],
                onChanged: (v) async {
                  if (_isMockNode(node['id'])) {
                    setState(() {
                      final index = nodes.indexWhere((n) => n['id'] == node['id']);
                      if (index != -1) nodes[index]['active'] = v;
                    });
                    _updateActiveNodes();
                  } else {
                    await supabaseService.updateNode(
                        nodeId: node['id'], active: v);
                    _fetchNodes();
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.location_on, size: 16, color: Colors.grey),
              const SizedBox(width: 6),
              Text(node["location"]),
            ],
          ),
          const SizedBox(height: 6),
          Text("Capacity: ${node["capacity"]} MW"),
          const Divider(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openNodeDialog(node: node),
                  icon: const Icon(Icons.edit),
                  label: const Text("Edit"),
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                onPressed: () => _deleteNode(node),
                icon: const Icon(Icons.delete, color: Colors.red),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
