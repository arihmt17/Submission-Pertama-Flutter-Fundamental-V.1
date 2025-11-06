// Minimal sealed Result classes used by providers
sealed class Result<T> {
  const Result();
}

final class Loading<T> extends Result<T> {
  const Loading();
}

final class Success<T> extends Result<T> {
  final T data;
  const Success(this.data);
}

final class Error<T> extends Result<T> {
  final String message;
  const Error(this.message);
}
