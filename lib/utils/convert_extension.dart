extension ConvertExtension<T> on T {
  R convert<R>(R Function(T e) fun) => fun(this);
}
