import 'package:flutter/material.dart';
import '../supabase/supabase_client.dart';

class PaymentStatus extends StatefulWidget {
  final List<Map<String, dynamic>> payments;
  final SupabaseService supabaseService;

  const PaymentStatus({
    super.key,
    required this.payments,
    required this.supabaseService,
  });

  @override
  State<PaymentStatus> createState() => _PaymentStatusState();
}

class _PaymentStatusState extends State<PaymentStatus> with SingleTickerProviderStateMixin {
  late List<Map<String, dynamic>> payments;
  late SupabaseService supabaseService;
  bool isLoading = true;
  late TabController _tabController;

  final List<String> _months = [
    "January", "February", "March", "April", "May", "June",
    "July", "August", "September", "October", "November", "December"
  ];

  @override
  void initState() {
    super.initState();
    payments = widget.payments;
    supabaseService = widget.supabaseService;
    _tabController = TabController(length: 2, vsync: this);
    _loadPayments();
  }

  /// Load payments from Supabase
  Future<void> _loadPayments() async {
    setState(() => isLoading = true);
    try {
      final fetchedPayments = await supabaseService.fetchPayments();
      setState(() {
        payments = fetchedPayments;
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to load payments: $e")),
      );
    }
  }

  String _getMonthName(String? dateStr) {
    if (dateStr == null) return "Unknown";
    try {
      final date = DateTime.parse(dateStr);
      return _months[date.month - 1];
    } catch (e) {
      return dateStr; // fallback
    }
  }

  /// Edit a payment (amount & paid status)
  Future<void> _editPayment(Map<String, dynamic> payment) async {
    final amountController =
    TextEditingController(text: payment["amount"].toString());
    bool isPaid = payment["paid"];

    await showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text("Update Payment"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("User: ${payment["user_name"] ?? payment["user"]}"),
              const SizedBox(height: 10),
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: "Amount",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              StatefulBuilder(
                builder: (context, setStateDialog) {
                  return SwitchListTile(
                    title: const Text("Paid"),
                    value: isPaid,
                    onChanged: (value) =>
                        setStateDialog(() => isPaid = value),
                  );
                },
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () async {
                try {
                  // Correct function call to update payment
                  await supabaseService.updatePayment(
                    paymentId: payment["id"],
                    amount: int.tryParse(amountController.text) ?? payment["amount"],
                    paid: isPaid,
                  );

                  Navigator.pop(context);
                  _loadPayments(); // Refresh list

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                          "${payment["user_name"] ?? payment["user"]} payment updated!"
                      ),
                    ),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Failed to update payment: $e")),
                  );
                }
              },
              child: const Text("Update"),
            ),

          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final paidPayments = payments.where((p) => p["paid"] == true).toList();
    final unpaidPayments = payments.where((p) => p["paid"] == false).toList();

    final totalPaid = paidPayments.fold(0, (sum, p) => sum + (p["amount"] as int));
    final totalUnpaid = unpaidPayments.fold(0, (sum, p) => sum + (p["amount"] as int));

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text("Payment Status"),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.green, Colors.blue],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: "Paid History"),
            Tab(text: "Unpaid / Pending"),
          ],
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Summary Section
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      _summaryCard("Total Paid", "৳ $totalPaid", Colors.green),
                      const SizedBox(width: 12),
                      _summaryCard("Total Pending", "৳ $totalUnpaid", Colors.red),
                    ],
                  ),
                ),
                // Lists Section
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildPaymentList(paidPayments, true),
                      _buildPaymentList(unpaidPayments, false),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildPaymentList(List<Map<String, dynamic>> list, bool isPaidTab) {
    if (list.isEmpty) {
      return Center(
        child: Text(
          isPaidTab ? "No payment history found" : "No pending bills",
          style: const TextStyle(color: Colors.white54),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final payment = list[index];
        return GestureDetector(
          onTap: () => _editPayment(payment),
          child: _paymentCard(payment),
        );
      },
    );
  }

  Widget _summaryCard(String title, String amount, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 8),
            Text(
              amount,
              style: TextStyle(
                color: color,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _paymentCard(Map<String, dynamic> payment) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                payment["user_name"] ?? payment["user"],
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              // Show Month Name if possible, else raw date
              Text(
                "Month: ${_getMonthName(payment["date"])}", 
                style: const TextStyle(color: Colors.grey)
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                "৳ ${payment["amount"]}",
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 6),
              Chip(
                label: Text(
                  payment["paid"] ? "Paid" : "Unpaid",
                  style: TextStyle(
                    color: payment["paid"] ? Colors.green : Colors.red,
                  ),
                ),
                backgroundColor: payment["paid"]
                    ? Colors.green.shade50
                    : Colors.red.shade50,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
