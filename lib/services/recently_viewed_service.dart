import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class RecentlyViewedService {
  final SupabaseClient _supabase = Supabase.instance.client;
  
  Future<bool> addRecentlyViewed(int houseId) async {
    try {
      final token = _supabase.auth.currentSession?.accessToken;
      
      final response = await http.post(
        Uri.parse('http://127.0.0.1:8000/boarding-houses/$houseId/recently-viewed'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );
      
      return response.statusCode == 200;
    } catch (e) {
      print('Error adding recently viewed: $e');
      return false;
    }
  }
  
  Future<List<dynamic>> getRecentlyViewed() async {
    try {
      final token = _supabase.auth.currentSession?.accessToken;
      
      final response = await http.get(
        Uri.parse('http://127.0.0.1:8000/boarding-houses/recently-viewed/my'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return [];
    } catch (e) {
      print('Error getting recently viewed: $e');
      return [];
    }
  }
  
  Future<bool> clearRecentlyViewed() async {
    try {
      final token = _supabase.auth.currentSession?.accessToken;
      
      final response = await http.delete(
        Uri.parse('http://127.0.0.1:8000/boarding-houses/recently-viewed/clear'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );
      
      return response.statusCode == 200;
    } catch (e) {
      print('Error clearing recently viewed: $e');
      return false;
    }
  }
}