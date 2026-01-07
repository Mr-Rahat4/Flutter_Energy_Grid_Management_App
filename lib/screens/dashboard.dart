import 'package:flutter/material.dart';
import 'user_management.dart';
import 'payment_status.dart';
import 'node_list_page.dart';
import 'billing_management.dart';
import 'profile_page.dart';
import 'ConsumptionPage.dart';
import '../supabase/supabase_client.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  final supabaseService = SupabaseService();

  List<Map<String, dynamic>> users = [];
  List<Map<String, dynamic>> payments = [];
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
  List<Map<String, dynamic>> consumptions = [];

  final int ratePerUnit = 10;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  /// Load all data from Supabase
  Future<void> _loadData() async {
    setState(() => isLoading = true);
    try {
      final fetchedUsers = await supabaseService.fetchUsers();
      final fetchedPayments = await supabaseService.fetchPayments();
      final fetchedNodes = await supabaseService.fetchNodes();
      final fetchedConsumptions = await supabaseService.fetchConsumptions();

      setState(() {
        users = fetchedUsers;
        payments = fetchedPayments;
        // Only override mock nodes if fetched nodes are not empty
        if (fetchedNodes.isNotEmpty) {
          nodes = fetchedNodes;
        }
        consumptions = fetchedConsumptions;
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
      // We don't show snackbar here immediately to avoid popup on startup if network is slow/failing for mock data case
      debugPrint('Failed to load data: $e');
    }
  }

  int get totalUsers => users.length;

  int get activeNodes => nodes.where((n) => n["active"] == true).length;

  int get totalEnergyUsage =>
      consumptions.fold(0, (s, c) => s + (c["unit"] as int));

  int get totalUnpaid {
    int total = 0;
    for (var payment in payments) {
      if (!(payment["paid"] as bool)) {
        // If the database returns integer amount directly in payments, we use that. 
        // Our fetchPayments returns amount.
        total += (payment["amount"] as int);
      }
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),

      /// Drawer Menu
      drawer: Drawer(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  const DrawerHeader(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [Colors.green, Colors.blue]),
                    ),
                    child: Text(
                      "EnerGrid Menu",
                      style: TextStyle(color: Colors.white, fontSize: 22),
                    ),
                  ),

                  _menuItem(Icons.person, "User Management", () async {
                    Navigator.pop(context);
                    // Wait for UserManagement to return so we can refresh data
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => UserManagement(
                          users: users,
                          payments: payments,
                          availableNodes: nodes, // Pass available nodes
                        ),
                      ),
                    );
                    // Refresh data when returning from UserManagement to update "Total Users" count
                    _loadData();
                  }),

                  _menuItem(Icons.payment, "Payment Status", () async {
                    Navigator.pop(context);
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PaymentStatus(
                          payments: payments,
                          supabaseService: supabaseService,
                        ),
                      ),
                    );
                    _loadData();
                  }),

                  _menuItem(Icons.device_hub, "Node Management", () async {
                    Navigator.pop(context);
                    
                    // Pass current nodes to NodeListPage and await result
                    final updatedNodes = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => NodeListPage(
                          supabaseService: supabaseService,
                          initialNodes: nodes,
                        ),
                      ),
                    );

                    // Update state with returned nodes (useful for mock data consistency)
                    if (updatedNodes != null && updatedNodes is List<Map<String, dynamic>>) {
                      setState(() {
                        nodes = updatedNodes;
                      });
                    }

                    _loadData();
                  }),
                  
                   _menuItem(Icons.analytics, "Consumption Analytics", () async {
                    Navigator.pop(context);
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ConsumptionPage(
                          users: users,
                          nodes: nodes,
                          consumptions: consumptions,
                        ),
                      ),
                    );
                    _loadData();
                  }),

                  _menuItem(Icons.attach_money, "Billing Management", () async {
                    Navigator.pop(context);
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BillingManagement(
                          supabaseService: supabaseService,
                          ratePerUnit: ratePerUnit,
                        ),
                      ),
                    );
                    _loadData();
                  }),
                ],
              ),
            ),
            
            // Pinned to bottom
            const Divider(),
            _menuItem(Icons.account_circle, "Profile", () async {
              Navigator.pop(context);
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ProfilePage(),
                ),
              );
            }),
            const SizedBox(height: 16),
          ],
        ),
      ),

      /// AppBar
      appBar: AppBar(
        title: const Text("EnerGrid"),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Colors.green, Colors.blue]),
          ),
        ),
      ),

      /// Body
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
        padding: const EdgeInsets.all(16),
        child: GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          children: [
            OverviewCard(
              title: "Total Users",
              value: "$totalUsers",
              icon: Icons.person,
              color: Colors.blue,
            ),
            OverviewCard(
              title: "Active Nodes",
              value: "$activeNodes",
              icon: Icons.device_hub,
              color: Colors.purple,
            ),
            OverviewCard(
              title: "Unpaid Bills",
              value: "৳ $totalUnpaid",
              icon: Icons.attach_money,
              color: Colors.orange,
            ),
            OverviewCard(
              title: "Energy Usage (MW)",
              value: "$totalEnergyUsage",
              icon: Icons.flash_on,
              color: Colors.green,
            ),
          ],
        ),
      ),
    );
  }

  ListTile _menuItem(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      onTap: onTap,
    );
  }
}

/// Overview Card Widget
class OverviewCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const OverviewCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
