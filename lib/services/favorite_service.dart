import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class FavoriteService {
  final SupabaseClient _supabase = Supabase.instance.client;
  
  Future<bool> addFavorite(int houseId) async {
    try {
      final token = _supabase.auth.currentSession?.accessToken;
      
      final response = await http.post(
        Uri.parse('http://127.0.0.1:8000/boarding-houses/$houseId/favorite'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );
      
      return response.statusCode == 200;
    } catch (e) {
      print('Error adding favorite: $e');
      return false;
    }
  }
  
  Future<bool> removeFavorite(int houseId) async {
    try {
      final token = _supabase.auth.currentSession?.accessToken;
      
      final response = await http.delete(
        Uri.parse('http://127.0.0.1:8000/boarding-houses/$houseId/favorite'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );
      
      return response.statusCode == 200;
    } catch (e) {
      print('Error removing favorite: $e');
      return false;
    }
  }
  
  Future<bool> isFavorited(int houseId) async {
    try {
      final token = _supabase.auth.currentSession?.accessToken;
      
      final response = await http.get(
        Uri.parse('http://127.0.0.1:8000/boarding-houses/$houseId/favorite/status'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['is_favorited'] ?? false;
      }
      return false;
    } catch (e) {
      print('Error checking favorite: $e');
      return false;
    }
  }
  
  Future<List<dynamic>> getMyFavorites() async {
    try {
      final token = _supabase.auth.currentSession?.accessToken;
      
      final response = await http.get(
        Uri.parse('https://booking-app-backend-abdm.onrender.com/boarding-houses/favorites/my'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return [];
    } catch (e) {
      print('Error getting favorites: $e');
      return [];
    }
  }
}