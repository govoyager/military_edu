import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:military_edu_app/models/news_article.dart';
import 'package:military_edu_app/services/news_service.dart';
import 'package:military_edu_app/utils/constants.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:url_launcher/url_launcher.dart';

enum NewsSortOption { newest, oldest, source, country }

class NewsLibraryScreen extends StatefulWidget {
  const NewsLibraryScreen({super.key});

  @override
  State<NewsLibraryScreen> createState() => _NewsLibraryScreenState();
}

class _NewsLibraryScreenState extends State<NewsLibraryScreen> {
  final NewsService _newsService = NewsService();
  final TextEditingController _searchController = TextEditingController();
  NewsSortOption _sortOption = NewsSortOption.newest;
  String _searchQuery = "";

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<NewsArticle> _filterAndSortNews(List<NewsArticle> news) {
    // 1. Filter by Search Query
    var filtered = news.where((article) {
      final query = _searchQuery.toLowerCase();
      return article.title.toLowerCase().contains(query) ||
             article.description.toLowerCase().contains(query) ||
             article.sourceId.toLowerCase().contains(query) ||
             article.countries.any((c) => c.toLowerCase().contains(query));
    }).toList();

    // 2. Sort
    switch (_sortOption) {
      case NewsSortOption.newest:
        filtered.sort((a, b) => b.pubDate.compareTo(a.pubDate));
        break;
      case NewsSortOption.oldest:
        filtered.sort((a, b) => a.pubDate.compareTo(b.pubDate));
        break;
      case NewsSortOption.source:
        filtered.sort((a, b) => a.sourceId.toLowerCase().compareTo(b.sourceId.toLowerCase()));
        break;
      case NewsSortOption.country:
        filtered.sort((a, b) {
          final aCountry = a.countries.isNotEmpty ? a.countries.first.toLowerCase() : "";
          final bCountry = b.countries.isNotEmpty ? b.countries.first.toLowerCase() : "";
          return aCountry.compareTo(bCountry);
        });
        break;
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          _buildSearchBox(),
          _buildNewsList(),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      floating: true,
      pinned: true,
      backgroundColor: AppColors.backgroundDark,
      elevation: 0,
      title: Text(
        "INTEL ARCHIVE",
        style: GoogleFonts.outfit(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 18,
          letterSpacing: 1.2,
        ),
      ),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        PopupMenuButton<NewsSortOption>(
          icon: const Icon(Icons.sort, color: AppColors.primary),
          onSelected: (option) {
            setState(() => _sortOption = option);
          },
          itemBuilder: (context) => [
            const PopupMenuItem(value: NewsSortOption.newest, child: Text("Newest First")),
            const PopupMenuItem(value: NewsSortOption.oldest, child: Text("Oldest First")),
            const PopupMenuItem(value: NewsSortOption.source, child: Text("Sort by Source")),
            const PopupMenuItem(value: NewsSortOption.country, child: Text("Sort by Country")),
          ],
        ),
      ],
    );
  }

  Widget _buildSearchBox() {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: TextField(
            controller: _searchController,
            onChanged: (val) => setState(() => _searchQuery = val),
            style: GoogleFonts.outfit(color: Colors.white),
            decoration: InputDecoration(
              hintText: "SEARCH TACTICAL REPORTS...",
              hintStyle: GoogleFonts.outfit(color: Colors.white24, fontSize: 13),
              prefixIcon: const Icon(Icons.search, color: Colors.white24, size: 20),
              suffixIcon: _searchQuery.isNotEmpty 
                ? IconButton(
                    icon: const Icon(Icons.close, color: Colors.white24, size: 18),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = "");
                    },
                  )
                : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 15),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNewsList() {
    return StreamBuilder<List<NewsArticle>>(
      stream: _newsService.getNewsStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SliverFillRemaining(
            child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
          );
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return SliverFillRemaining(
            child: Center(
              child: Text(
                "No Intel Available",
                style: GoogleFonts.outfit(color: Colors.white38),
              ),
            ),
          );
        }

        final news = _filterAndSortNews(snapshot.data!);

        if (news.isEmpty) {
          return SliverFillRemaining(
            child: Center(
              child: Text(
                "No reports match your query",
                style: GoogleFonts.outfit(color: Colors.white38),
              ),
            ),
          );
        }

        return SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final article = news[index];
                return _buildNewsCard(context, article);
              },
              childCount: news.length,
            ),
          ),
        );
      },
    );
  }

  Widget _buildNewsCard(BuildContext context, NewsArticle article) {
    return GestureDetector(
      onTap: () async {
        final url = Uri.parse(article.link);
        try {
          if (await canLaunchUrl(url)) {
            await launchUrl(url, mode: LaunchMode.externalApplication);
          } else {
            await launchUrl(url, mode: LaunchMode.externalApplication);
          }
        } catch (e) {
          debugPrint('Could not launch ${article.link}: $e');
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.1)),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (article.imageUrl != null)
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    bottomLeft: Radius.circular(16),
                  ),
                  child: CachedNetworkImage(
                    imageUrl: article.imageUrl!,
                    width: 100,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(color: Colors.white10),
                    errorWidget: (context, url, error) => Container(
                      width: 100,
                      color: Colors.grey.withOpacity(0.1),
                      child: const Icon(Icons.broken_image, color: Colors.white24),
                    ),
                  ),
                )
              else
                Container(
                  width: 100,
                  decoration: const BoxDecoration(
                    color: Colors.white10,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(16),
                      bottomLeft: Radius.circular(16),
                    ),
                  ),
                  child: const Icon(Icons.newspaper, color: Colors.white24),
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        article.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        article.description,
                        style: GoogleFonts.outfit(
                          color: Colors.white.withOpacity(0.6),
                          fontSize: 12,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      const Spacer(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              article.sourceId.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                color: AppColors.primary,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            timeago.format(article.pubDate),
                            style: GoogleFonts.outfit(
                              color: Colors.white24,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
