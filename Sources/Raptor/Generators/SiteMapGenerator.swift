//
// SiteMapGenerator.swift
// Raptor
// https://raptor.build
// See LICENSE for license information.
//

import Foundation

/// Generates `sitemap.xml` files for a site, including localized versions and a sitemap index when applicable.
struct SiteMapGenerator: Sendable {
    var site: SiteContext
    var siteMap: [Location]
    var locale: Locale

    /// Generates a sitemap for the current locale, including URLs and priorities.
    /// - Returns: A complete XML string representing a single sitemap.
    func generateSiteMap() -> String {
        let baseURL = site.url
        let locale = locale
        let isDefaultLocale = locale == site.defaultLocale
        let isLocalized = site.isMultilingual && !isDefaultLocale

        let prefix = isLocalized ? locale.asRFC5646.lowercased() : ""

        let urls = siteMap.map { entry in
            let absolute = Self.absoluteURL(base: baseURL, components: [prefix, entry.path])
            return """
            <url>
              <loc>\(absolute)</loc>
              <priority>\(entry.priority)</priority>
            </url>
            """
        }.joined(separator: "\n")

        return """
        <?xml version="1.0" encoding="UTF-8"?>
        <urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
        \(urls)
        </urlset>
        """
    }

    /// Generates a top-level `sitemap.xml` index when multiple locales are configured.
    ///
    /// This method creates a single `sitemapindex` file in the root of the build directory,
    /// referencing each locale-specific sitemap (e.g., `/en-us/sitemap.xml`, `/it/sitemap.xml`).
    /// Search engines can use this index to discover all localized versions of the site.
    ///
    /// - Returns: None. Writes `sitemap.xml` directly into the root of the build directory.
    static func generateSitemapIndex(for site: SiteContext) -> String? {
        guard site.isMultilingual else { return nil }

        let indexXML = site.locales.map { locale in
            let id = locale.asRFC5646.lowercased()
            let loc = absoluteURL(base: site.url, components: [id, "sitemap.xml"])
            return "<sitemap><loc>\(loc)</loc></sitemap>"
        }.joined(separator: "\n")

        return """
        <?xml version="1.0" encoding="UTF-8"?>
        <sitemapindex xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
        \(indexXML)
        </sitemapindex>
        """
    }

    /// Joins a base URL and path components with exactly one slash between each part.
    /// An empty path gives the site root with a trailing slash, e.g. `https://example.com/`.
    static func absoluteURL(base: URL, components: [String]) -> String {
        let slashes = CharacterSet(charactersIn: "/")
        let root = base.absoluteString.trimmingCharacters(in: slashes)
        let path = components
            .map { $0.trimmingCharacters(in: slashes) }
            .filter { !$0.isEmpty }
            .joined(separator: "/")
        return root + "/" + path
    }
}
