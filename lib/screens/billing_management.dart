import 'package:flutter/material.dart';
import '../supabase/supabase_client.dart';

class BillingManagement extends StatefulWidget {
  final SupabaseService supabaseService;
  final int ratePerUnit; // Rate per unit (default 10)

  const BillingManagement({
    super.key,
    required this.supabaseService,
    this.ratePerUnit = 10,
  });

  @override
  State<BillingManagement> createState() => _BillingManagementState();
}

class _BillingManagementState extends State<BillingManagement> {
  late SupabaseService supabaseService;
  List<Map<String, dynamic>> users = [];
  List<Map<String, dynamic>> nodes = [];
  List<Map<String, dynamic>> payments = [];
  List<Map<String, dynamic>> consumptions = [];
  bool isLoading = true;

  final List<String> _months = [
    "January", "February", "March", "April", "May", "June",
    "July", "August", "September", "October", "November", "December"
  ];

  @override
  void initState() {
    super.initState();
    supabaseService = widget.supabaseService;
    _loadBillingData();
  }

  /// Load data from Supabase
  Future<void> _loadBillingData() async {
    setState(() => isLoading = true);
    try {
      final fetchedUsers = await supabaseService.fetchUsers();
      final fetchedNodes = await supabaseService.fetchNodes();
      final fetchedPayments = await supabaseService.fetchPayments();
      final fetchedConsumptions = await supabaseService.fetchConsumptions();

      setState(() {
        users = fetchedUsers;
        nodes = fetchedNodes;
        payments = fetchedPayments;
        consumptions = fetchedConsumptions;
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to load data: $e")),
      );
    }
  }

  Future<void> _payBill(Map<String, dynamic> payment) async {
    try {
      await supabaseService.updatePayment(
        paymentId: payment["id"],
        amount: payment["amount"],
        paid: true,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Bill paid successfully!")),
      );
      _loadBillingData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to mark bill as paid: $e")),
      );
    }
  }

  /// Check if the connected node is active
  bool _isNodeActive(String? nodeName) {
    if (nodeName == null) return false;
    final node = nodes.firstWhere((n) => n["name"] == nodeName, orElse: () => {});
    return node["active"] == true;
  }

  void _showGenerateBillDialog(Map<String, dynamic> user) {
    String selectedMonth = _months[DateTime.now().month - 1];
    TextEditingController unitCtrl = TextEditingController();
    int calculatedAmount = 0;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: Text("Generate Bill for ${user['name']}"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Month Selector
                  DropdownButtonFormField<String>(
                    value: selectedMonth,
                    decoration: const InputDecoration(labelText: "Select Month"),
                    items: _months.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                    onChanged: (val) {
                      if (val != null) setStateDialog(() => selectedMonth = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  // Unit Input
                  TextField(
                    controller: unitCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: "Consumed Units (kWh)"),
                    onChanged: (val) {
                      final units = int.tryParse(val) ?? 0;
                      setStateDialog(() {
                        calculatedAmount = units * widget.ratePerUnit;
                      });
                    },
                  ),
                  const SizedBox(height: 20),
                  // Auto Calculated Amount
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Bill Amount:", style: TextStyle(fontWeight: FontWeight.bold)),
                        Text(
                          "৳ $calculatedAmount",
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Cancel"),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (unitCtrl.text.isEmpty) return;
                    
                    final int units = int.tryParse(unitCtrl.text) ?? 0;
                    if (units <= 0) return;

                    // Find Node ID
                    String? nodeId;
                    try {
                      final nodeName = user['connected_node'];
                      if (nodeName != null) {
                        final node = nodes.firstWhere((n) => n['name'] == nodeName, orElse: () => {});
                        nodeId = node['id'];
                      }
                    } catch (_) {}

                    // Date String (e.g., 2024-03-01)
                    final monthIndex = _months.indexOf(selectedMonth) + 1;
                    final year = DateTime.now().year;
                    final dateStr = "$year-${monthIndex.toString().padLeft(2, '0')}-01";

                    try {
                      String? finalNodeId = nodeId ?? (nodes.isNotEmpty ? nodes.first['id'] : null);
                      
                      if (finalNodeId != null) {
                         await supabaseService.addConsumption(
                          userId: user['id'],
                          nodeId: finalNodeId,
                          unit: units,
                          date: dateStr,
                        );
                      }

                      await supabaseService.addPayment(
                        userId: user['id'],
                        amount: calculatedAmount,
                        paid: false,
                        date: dateStr, 
                      );

                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Bill generated successfully!")),
                      );
                      _loadBillingData();

                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Error generating bill: $e")),
                      );
                    }
                  },
                  child: const Text("Generate"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF4FBF9),
      appBar: AppBar(
        title: const Text("Billing Management"),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Colors.green, Colors.blue]),
          ),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : users.isEmpty
          ? const Center(child: Text("No users found"))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: users.length,
        itemBuilder: (context, index) {
          final user = users[index];
          final userPayments = payments.where((p) => 
              (p["user_id"] == user["id"] || p["user_name"] == user["name"]) && 
              p["paid"] == false
          ).toList();

          final bool isConnectedNodeActive = _isNodeActive(user["connected_node"]);

          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user["name"],
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          if (user["connected_node"] != null)
                            Row(
                              children: [
                                Text(
                                  "Node: ${user["connected_node"]}",
                                  style: TextStyle(color: Colors.grey[600], fontSize: 13),
                                ),
                                const SizedBox(width: 8),
                                if (!isConnectedNodeActive)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.red.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      "DEACTIVATED",
                                      style: TextStyle(color: Colors.red, fontSize: 10, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                              ],
                            ),
                        ],
                      ),
                      
                      // Add Bill Button - Disabled if Node is Inactive
                      isConnectedNodeActive 
                      ? ElevatedButton.icon(
                        onPressed: () => _showGenerateBillDialog(user),
                        icon: const Icon(Icons.add_chart, size: 18),
                        label: const Text("Add Bill"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue.shade50,
                          foregroundColor: Colors.blue,
                          elevation: 0,
                        ),
                      )
                      : Tooltip(
                          message: "Cannot add bill: Connected node is deactivated",
                          child: ElevatedButton.icon(
                            onPressed: null, // Disable button
                            icon: const Icon(Icons.block, size: 18),
                            label: const Text("Node Inactive"),
                             style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey.shade200,
                              foregroundColor: Colors.grey,
                              elevation: 0,
                            ),
                          ),
                        ),
                    ],
                  ),
                  
                  if (userPayments.isNotEmpty) ...[
                    const Divider(height: 24),
                    const Text("Unpaid Bills:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
                    const SizedBox(height: 8),
                    ...userPayments.map((bill) {
                       // Format date if possible
                       String dateDisplay = bill["date"] ?? "Unknown Date";
                       try {
                         // If date is ISO string, try to show readable month
                         DateTime d = DateTime.parse(dateDisplay);
                         dateDisplay = _months[d.month - 1]; // Just month name
                       } catch (_) {}

                       return Container(
                         margin: const EdgeInsets.only(bottom: 8),
                         padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                         decoration: BoxDecoration(
                           color: Colors.orange.withValues(alpha: 0.1),
                           borderRadius: BorderRadius.circular(8),
                         ),
                         child: Row(
                           mainAxisAlignment: MainAxisAlignment.spaceBetween,
                           children: [
                             Text("$dateDisplay: ৳${bill['amount']}"),
                             SizedBox(
                               height: 30,
                               child: ElevatedButton(
                                 onPressed: () => _payBill(bill),
                                 style: ElevatedButton.styleFrom(
                                   padding: const EdgeInsets.symmetric(horizontal: 12),
                                   backgroundColor: Colors.green,
                                 ),
                                 child: const Text("Pay", style: TextStyle(fontSize: 12)),
                               ),
                             ),
                           ],
                         ),
                       );
                    }),
                  ]
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
