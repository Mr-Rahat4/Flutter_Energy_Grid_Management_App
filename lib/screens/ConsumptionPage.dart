import 'package:flutter/material.dart';
import '../supabase/supabase_client.dart';

class ConsumptionPage extends StatefulWidget {
  final List<Map<String, dynamic>> users;
  final List<Map<String, dynamic>> nodes;
  final List<Map<String, dynamic>> consumptions;
  final int ratePerUnit; // Added to calculate bill

  const ConsumptionPage({
    super.key,
    required this.users,
    required this.nodes,
    required this.consumptions,
    this.ratePerUnit = 10, // Default rate
  });

  @override
  State<ConsumptionPage> createState() => _ConsumptionPageState();
}

class _ConsumptionPageState extends State<ConsumptionPage> {
  final SupabaseService _supabaseService = SupabaseService();

  String _getUserName(dynamic userId) {
    if (userId == null) return 'Unknown';
    if (widget.users.isEmpty) return userId.toString();
    
    final user = widget.users.firstWhere(
      (u) => u['id'].toString() == userId.toString(),
      orElse: () => {'name': null},
    );
    return user['name'] ?? userId.toString();
  }

  String _getNodeName(dynamic nodeId) {
    if (nodeId == null) return 'Unknown';
    if (widget.nodes.isEmpty) return nodeId.toString();
    
    final node = widget.nodes.firstWhere(
      (n) => n['id'].toString() == nodeId.toString(),
      orElse: () => {'name': null},
    );
    return node['name'] ?? nodeId.toString();
  }

  int _getUnits(Map<String, dynamic> c) {
    return (c['unit'] ?? c['units'] ?? 0) as int;
  }

  dynamic _getDate(Map<String, dynamic> c) {
     return c['date'] ?? c['created_at'] ?? DateTime.now().toString();
  }

  void _updateConsumption(int index) {
    var consumption = widget.consumptions[index];
    int currentUnits = _getUnits(consumption);
    
    TextEditingController unitCtrl =
        TextEditingController(text: currentUnits.toString());

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Update Consumption"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: unitCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Units Consumed"),
            ),
            const SizedBox(height: 8),
            const Text(
              "Note: Updating this will also recalculate the bill amount for this date.",
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              int newUnits = int.tryParse(unitCtrl.text) ?? currentUnits;
              
              if (newUnits != currentUnits) {
                try {
                  // 1. Update Consumption in DB
                  if (consumption['id'] != null) {
                    await _supabaseService.updateConsumption(
                      consumptionId: consumption['id'],
                      unit: newUnits,
                    );

                    // 2. Recalculate Bill Amount
                    int newBillAmount = newUnits * widget.ratePerUnit;
                    
                    // 3. Update Payment (Bill) in DB
                    // Ensure date format matches 'YYYY-MM-DD' as stored in payments table.
                    // Consumptions date might be ISO string (e.g. 2024-03-01T00:00:00...)
                    String rawDate = _getDate(consumption).toString();
                    String dateStr;
                    try {
                       DateTime dt = DateTime.parse(rawDate);
                       dateStr = "${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}";
                    } catch (_) {
                       // Fallback splitting
                       dateStr = rawDate.split(" ")[0].split("T")[0];
                    }
                    
                    await _supabaseService.updatePaymentByDateAndUser(
                      userId: consumption['user_id'] ?? consumption['user'],
                      date: dateStr, 
                      amount: newBillAmount,
                    );

                    // 4. Update Local State
                    setState(() {
                      consumption["unit"] = newUnits;
                    });
                    
                    if (!mounted) return;
                    Navigator.pop(context);
                    
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Consumption & Bill updated to ৳$newBillAmount")),
                    );
                  } else {
                    setState(() => consumption["unit"] = newUnits);
                    Navigator.pop(context);
                  }
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Error updating: $e")),
                  );
                }
              } else {
                Navigator.pop(context);
              }
            },
            child: const Text("Update"),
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
        title: const Text("User Consumption List"),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Colors.green, Colors.blue]),
          ),
        ),
      ),
      body: widget.consumptions.isEmpty 
        ? const Center(child: Text("No consumption records found"))
        : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: List.generate(
            widget.consumptions.length,
            (index) => _consumptionCard(widget.consumptions[index], index),
          ),
        ),
      ),
    );
  }

  Widget _consumptionCard(Map<String, dynamic> consumption, int index) {
    String userName = _getUserName(consumption['user_id'] ?? consumption['user']);
    String nodeName = _getNodeName(consumption['node_id'] ?? consumption['node']);
    int units = _getUnits(consumption);
    dynamic date = _getDate(consumption);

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
          /// USER & NODE
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  "$userName - $nodeName",
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit, color: Colors.blue),
                onPressed: () => _updateConsumption(index),
              ),
            ],
          ),
          const SizedBox(height: 8),

          /// UNITS & DATE
          Row(
            children: [
              const Icon(Icons.flash_on, size: 16, color: Colors.grey),
              const SizedBox(width: 6),
              Text("Units: $units"),
              const SizedBox(width: 20),
              const Icon(Icons.date_range, size: 16, color: Colors.grey),
              const SizedBox(width: 6),
              // Simple date formatting or string display
              Expanded(
                child: Text(
                  "Date: ${date.toString().split(' ')[0].split('T')[0]}",
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
