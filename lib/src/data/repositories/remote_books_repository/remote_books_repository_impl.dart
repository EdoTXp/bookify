import 'package:bookify/src/data/data_sources/remote_books_data_source/remote_books_data_source.dart';
import 'package:bookify/src/domain/models/book_model.dart';

import 'remote_books_repository.dart';

class RemoteBooksRepositoryImpl implements RemoteBooksRepository {
  final RemoteBooksDataSource _booksDataSource;

  RemoteBooksRepositoryImpl(this._booksDataSource);

  @override
  Future<List<BookModel>> findBooksByAuthor({required String author}) async {
    return await _booksDataSource.findBooksByAuthor(author: author);
  }

  @override
  Future<List<BookModel>> findBooksByIsbn({required String isbn}) async {
    return await _booksDataSource.findBooksByIsbn(isbn: isbn);
  }

  @override
  Future<List<BookModel>> findBooksByPublisher({
    required String publisher,
  }) async {
    return await _booksDataSource.findBooksByPublisher(publisher: publisher);
  }

  @override
  Future<List<BookModel>> findBooksByCategory({
    required String category,
  }) async {
    return await _booksDataSource.findBooksByCategory(category: category);
  }

  @override
  Future<List<BookModel>> findBooksByTitle({required String title}) async {
    return await _booksDataSource.findBooksByTitle(title: title);
  }

  @override
  Future<List<BookModel>> getAllBooks() async {
    return await _booksDataSource.getAllBooks();
  }
}
