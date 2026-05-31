import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class MessageService {
  final SupabaseClient _supabase = Supabase.instance.client;
  
  Future<bool> sendMessage({
    required int receiverId,
    required int boardingHouseId,
    required String message,
  }) async {
    try {
      final token = _supabase.auth.currentSession?.accessToken;
      
      final response = await http.post(
        Uri.parse('http://127.0.0.1:8000/boarding-houses/messages/send'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'receiver_id': receiverId,
          'boarding_house_id': boardingHouseId,
          'message': message,
        }),
      );
      
      return response.statusCode == 200;
    } catch (e) {
      print('Error sending message: $e');
      return false;
    }
  }
  
  Future<List<dynamic>> getConversation(int otherUserId, int houseId) async {
    try {
      final token = _supabase.auth.currentSession?.accessToken;
      
      final response = await http.get(
        Uri.parse('http://127.0.0.1:8000/boarding-houses/messages/conversation?other_user_id=$otherUserId&house_id=$houseId'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return [];
    } catch (e) {
      print('Error getting conversation: $e');
      return [];
    }
  }
  
  Future<List<dynamic>> getMyConversations() async {
    try {
      final token = _supabase.auth.currentSession?.accessToken;
      
      final response = await http.get(
        Uri.parse('http://127.0.0.1:8000/boarding-houses/messages/conversations'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return [];
    } catch (e) {
      print('Error getting conversations: $e');
      return [];
    }
  }
  
  Future<Map<String, dynamic>?> updateContact({
    String? phoneNumber,
    String? contactEmail,
  }) async {
    try {
      final token = _supabase.auth.currentSession?.accessToken;
      
      final response = await http.put(
        Uri.parse('http://127.0.0.1:8000/boarding-houses/users/contact'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'phone_number': phoneNumber,
          'contact_email': contactEmail,
        }),
      );
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      print('Error updating contact: $e');
      return null;
    }
  }
  
  Future<Map<String, dynamic>?> getUserContact(int userId) async {
    try {
      final response = await http.get(
        Uri.parse('http://127.0.0.1:8000/boarding-houses/users/$userId/contact'),
      );
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      print('Error getting user contact: $e');
      return null;
    }
  }
}