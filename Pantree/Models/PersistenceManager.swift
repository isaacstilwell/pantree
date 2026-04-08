//
//  PersistenceManager.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/8/26.
//

import Foundation

struct PersistenceManager {
    // wrapper for static functions that encode and decode user data for simple local storage
    
    static func save<T: Encodable>(_ value: T, to filename: String) {
        // tries to write data to a local json file at filename.json
        do {
            print("PersistenceManager: writing data to \(filename)")
            let url = fileURL(for: filename) // get full json filename path
            let data = try JSONEncoder().encode(value) // encode data
            try data.write(to: url, options: .atomic) // write encoded data to filepath
        } catch {
            print("PersistenceManager: failed to save \(filename): \(error)")
        }
    }

    static func load<T: Decodable>(_ type: T.Type, from filename: String) -> T? {
        do {
            print("PersistenceManager: reading data from \(filename)")
            let url = fileURL(for: filename) // get full json filename path
            let data = try Data(contentsOf: url) // extract encoded data from json file
            return try JSONDecoder().decode(type, from: data) // decode and return if successful
        } catch {
            print("PersistenceManager: failed to load \(filename): \(error)")
            // return nil if decoding failure
            return nil
        }
    }

    private static func fileURL(for filename: String) -> URL {
        // provide the full json url for a given filename
        URL.documentsDirectory.appendingPathComponent("\(filename).json")
    }
}
