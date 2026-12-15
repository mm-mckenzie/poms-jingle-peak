import Foundation

/// Reads the community hub's list. Only when the player opens Community; nothing is sent.
enum HubFetch {
    static func load(from url: URL = HubFeed.index, _ done: @escaping ([HubLevel]?) -> Void) {
        let req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10)
        URLSession.shared.dataTask(with: req) { data, response, _ in
            let ok = url.isFileURL || (response as? HTTPURLResponse)?.statusCode == 200
            let list = ok ? data.flatMap(HubFeed.decode) : nil
            DispatchQueue.main.async { done(list) }
        }.resume()
    }
}
