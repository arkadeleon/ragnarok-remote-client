//
//  ClientController.swift
//  RagnarokRemoteClient
//
//  Created by Leon Li on 2025/5/29.
//

import RagnarokGRF
import Vapor

struct ClientController: RouteCollection {
    let resourcesDirectory: URL

    private let grfArchives: [GRFArchive]

    init(resourcesDirectory: String) {
        let resourcesDirectory = URL(fileURLWithPath: resourcesDirectory)

        self.resourcesDirectory = resourcesDirectory

        let grfURLs = [
            resourcesDirectory.appending(path: "data.grf"),
        ]
        self.grfArchives = grfURLs.compactMap { url in
            try? GRFArchive(url: url)
        }
    }

    func boot(routes: any RoutesBuilder) throws {
        routes.get("**", use: client)
    }

    private func client(req: Request) async throws -> Response {
        guard let path = req.url.path.dropFirst().removingPercentEncoding?.precomposedStringWithCanonicalMapping else {
            throw Abort(.badRequest)
        }

        let components = path.split(separator: "/").map(String.init)
        guard components.count > 0 else {
            throw Abort(.badRequest)
        }

        let fileURL = resourcesDirectory.appending(path: path)
        let filePath = fileURL.path(percentEncoded: false)
        if FileManager.default.fileExists(atPath: filePath) {
            return try await req.fileio.asyncStreamFile(at: filePath)
        }

        let grfPath = GRFPath(components: components)
        for grfArchive in grfArchives {
            if let entryNode = grfArchive.entryNode(at: grfPath) {
                let data = try grfArchive.contentsOfEntryNode(at: entryNode.path)
                let body = Response.Body(data: data)
                return Response(body: body)
            }
        }

        throw Abort(.notFound)
    }
}
