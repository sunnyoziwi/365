abstract class Failure {
  final String message;
  const Failure(this.message);
}

class ServerFailure   extends Failure { const ServerFailure(super.m); }
class NetworkFailure  extends Failure { const NetworkFailure(super.m); }
class NotFoundFailure extends Failure { const NotFoundFailure(super.m); }
class CacheFailure    extends Failure { const CacheFailure(super.m); }