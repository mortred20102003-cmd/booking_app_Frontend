import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class ReviewService {
  final SupabaseClient _supabase = Supabase.instance.client;
  
  // Create a review
  Future<Map<String, dynamic>?> createReview({
    required int boardingHouseId,
    required int rating,
    required String? comment,
  }) async {
    try {
      final token = _supabase.auth.currentSession?.accessToken;
      
      final response = await http.post(
        Uri.parse('https://booking-app-backend-abdm.onrender.com/reviews/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'rating': rating,
          'comment': comment,
          'boarding_house_id': boardingHouseId,
        }),
      );
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return null;
      }
    } catch (e) {
      return null;
    }
  }
  
  // Get reviews for a boarding house
  Future<List<Map<String, dynamic>>> getReviews(int boardingHouseId) async {
    try {
      final response = await http.get(
        Uri.parse('https://booking-app-backend-abdm.onrender.com/reviews/$boardingHouseId'),
      );
      
      if (response.statusCode == 200) {
        List<dynamic> data = jsonDecode(response.body);
        return data.map((e) => e as Map<String, dynamic>).toList();
      } else {
        return [];
      }
    } catch (e) {
      return [];
    }
  }
}