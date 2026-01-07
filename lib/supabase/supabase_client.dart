import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  final SupabaseClient supabase = Supabase.instance.client;

  /// ---------------- USERS ----------------
  Future<List<Map<String, dynamic>>> fetchUsers() async {
    try {
      final response = await supabase.from('users').select();
      return List<Map<String, dynamic>>.from(response as List);
    } catch (e) {
      throw Exception('Failed to fetch users: $e');
    }
  }

  Future<Map<String, dynamic>> addUser({
    required String name,
    required String email,
    required String role,
    required bool active,
    String? connectedNode,
  }) async {
    try {
      final response = await supabase.from('users').insert({
        'name': name,
        'email': email,
        'role': role,
        'active': active,
        'connected_node': connectedNode,
      }).select().single();
      return response;
    } catch (e) {
      throw Exception('Failed to add user: $e');
    }
  }

  Future<void> updateUser({
    required String userId,
    String? name,
    String? email,
    String? role,
    bool? active,
    String? connectedNode,
  }) async {
    try {
      final data = <String, dynamic>{};
      if (name != null) data['name'] = name;
      if (email != null) data['email'] = email;
      if (role != null) data['role'] = role;
      if (active != null) data['active'] = active;
      if (connectedNode != null) data['connected_node'] = connectedNode;

      await supabase.from('users').update(data).eq('id', userId);
    } catch (e) {
      throw Exception('Failed to update user: $e');
    }
  }

  Future<void> deleteUser(String userId) async {
    try {
      await supabase.from('users').delete().eq('id', userId);
    } catch (e) {
      throw Exception('Failed to delete user: $e');
    }
  }

  /// ---------------- PAYMENTS ----------------
  Future<List<Map<String, dynamic>>> fetchPayments() async {
    try {
      // Fetch all payments, joining with users table to get the name
      final response = await supabase
          .from('payments')
          .select('*, users(name)'); // users is the foreign table

      final paymentsList = response as List<dynamic>? ?? [];

      return paymentsList.map((p) => {
        "id": p["id"],
        "user_id": p["user_id"],
        "user_name": p["users"]?["name"] ?? "Unknown",
        "amount": p["amount"],
        "paid": p["paid"],
        "date": p["date"],
      }).toList();
    } catch (e) {
      throw Exception('Failed to fetch payments: $e');
    }
  }

  Future<void> updatePayment({
    required String paymentId,
    required int amount,
    required bool paid,
  }) async {
    try {
      await supabase
          .from('payments')
          .update({'amount': amount, 'paid': paid})
          .eq('id', paymentId);
    } catch (e) {
      throw Exception('Failed to update payment: $e');
    }
  }
  
  Future<void> addPayment({
      required String userId,
      required int amount,
      required bool paid,
      required String date,
  }) async {
      try {
          await supabase.from('payments').insert({
              'user_id': userId,
              'amount': amount,
              'paid': paid,
              'date': date
          });
      } catch (e) {
          throw Exception('Failed to add payment: $e');
      }
  }

  /// ---------------- NODES ----------------
  Future<List<Map<String, dynamic>>> fetchNodes() async {
    try {
      final response = await supabase.from('nodes').select();
      return List<Map<String, dynamic>>.from(response as List);
    } catch (e) {
      throw Exception('Failed to fetch nodes: $e');
    }
  }

  Future<void> addNode({
    required String name,
    required String location,
    required int capacity,
    required bool active,
  }) async {
    try {
      await supabase.from('nodes').insert({
        'name': name,
        'location': location,
        'capacity': capacity,
        'active': active,
      });
    } catch (e) {
      throw Exception('Failed to add node: $e');
    }
  }

  Future<void> updateNode({
    required String nodeId,
    String? name,
    String? location,
    int? capacity,
    bool? active,
  }) async {
    try {
      final data = <String, dynamic>{};
      if (name != null) data['name'] = name;
      if (location != null) data['location'] = location;
      if (capacity != null) data['capacity'] = capacity;
      if (active != null) data['active'] = active;

      await supabase.from('nodes').update(data).eq('id', nodeId);
    } catch (e) {
      throw Exception('Failed to update node: $e');
    }
  }

  Future<void> deleteNode(String nodeId) async {
    try {
      await supabase.from('nodes').delete().eq('id', nodeId);
    } catch (e) {
      throw Exception('Failed to delete node: $e');
    }
  }

  /// ---------------- CONSUMPTIONS ----------------
  Future<List<Map<String, dynamic>>> fetchConsumptions() async {
    try {
      final response = await supabase.from('consumptions').select();
      return List<Map<String, dynamic>>.from(response as List);
    } catch (e) {
      throw Exception('Failed to fetch consumptions: $e');
    }
  }
  
  Future<void> addConsumption({
    required String userId,
    required String nodeId,
    required int unit,
    required String date,
  }) async {
    try {
      await supabase.from('consumptions').insert({
        'user_id': userId,
        'node_id': nodeId,
        'unit': unit,
        'date': date,
      });
    } catch (e) {
      throw Exception('Failed to add consumption: $e');
    }
  }

  Future<void> updateConsumption({
    required String consumptionId,
    required int unit,
  }) async {
    try {
      await supabase
          .from('consumptions')
          .update({'unit': unit})
          .eq('id', consumptionId);
    } catch (e) {
      throw Exception('Failed to update consumption: $e');
    }
  }

  // Update payment by date and user_id to keep synced with consumption updates
  Future<void> updatePaymentByDateAndUser({
    required String userId,
    required String date,
    required int amount,
  }) async {
    try {
      // Find the payment for this user and date (assuming 1 bill per month/date)
      // Note: date string format must match exactly what was stored during addPayment
      // We might need to handle partial matches if date stored is full timestamp vs 'YYYY-MM-01'
      // For simplicity, we assume exact match or rely on month logic if implemented.
      
      // Let's try to update any payment for this user on this date
      await supabase
          .from('payments')
          .update({'amount': amount})
          .eq('user_id', userId)
          .eq('date', date)
          // Ideally check if not paid? Or update anyway? 
          // Usually we update unpaid bills. If paid, maybe warn or allow override.
          .eq('paid', false); 
          
    } catch (e) {
      throw Exception('Failed to auto-update bill amount: $e');
    }
  }
}
