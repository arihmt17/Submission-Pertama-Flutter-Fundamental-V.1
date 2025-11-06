import 'package:flutter/foundation.dart';
import '../../src/services/api_service.dart';
import '../../src/models/restaurant_detail.dart';
import '../../src/utils/error_mapper.dart';
import '../../core/state/result.dart';

class RestaurantDetailProvider with ChangeNotifier {
  final ApiService apiService;

  Result<RestaurantDetail> state = const Loading();
  bool _submitting = false;

  bool get submitting => _submitting;

  RestaurantDetailProvider({required this.apiService});

  RestaurantDetail? get detail {
    if (state is Success<RestaurantDetail>) {
      return (state as Success<RestaurantDetail>).data;
    }
    return null;
  }

  Future<void> load(String id) async {
    state = const Loading();
    notifyListeners();
    try {
      final d = await apiService.fetchRestaurantDetail(id);
      state = Success(d);
    } catch (e) {
      state = Error(friendlyErrorMessage(e));
    }
    notifyListeners();
  }

  Future<bool> submitReview(String id, String name, String review) async {
    _submitting = true;
    notifyListeners();
    try {
      final ok = await apiService.postReview(
        id: id,
        name: name,
        review: review,
      );
      if (ok) {
        await load(id);
      }
      return ok;
    } catch (e) {
      return false;
    } finally {
      _submitting = false;
      notifyListeners();
    }
  }
}
