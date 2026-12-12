//
//  EditPlaylistView.swift
//  Wavelength
//
//  Created by Touyengkong Yang on 2/22/26.
//

import SwiftUI
import SwiftData
import PhotosUI

struct EditPlaylistView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) var dismiss
    @Bindable var playlist: Playlist
    
    @State private var name: String = ""
    @State private var description: String = ""
    @State private var selectedPhoto: PhotosPickerItem? = nil
    @State private var coverImage: UIImage? = nil
    
    var body: some View {
        NavigationStack {
            Form {
                // Cover image
                Section("Cover Image") {
                    HStack {
                        Spacer()
                        ZStack {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.gray.opacity(0.2))
                                .frame(width: 120, height: 120)
                            
                            if let image = coverImage {
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 120, height: 120)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            } else {
                                Image(systemName: "music.note.list")
                                    .font(.system(size: 40))
                                    .foregroundColor(.gray)
                            }
                        }
                        Spacer()
                    }
                    .padding(.vertical, 8)
                    
                    PhotosPicker(selection: $selectedPhoto, matching: .images) {
                        Label("Choose Photo", systemImage: "photo")
                    }
                    
                    if coverImage != nil {
                        Button(role: .destructive) {
                            coverImage = nil
                            playlist.coverImageData = nil
                        } label: {
                            Label("Remove Photo", systemImage: "trash")
                        }
                    }
                }
                
                // Name
                Section("Name") {
                    TextField("Playlist name", text: $name)
                }
                
                // Description
                Section("Description") {
                    TextField("Add a description...", text: $description, axis: .vertical)
                        .lineLimit(4...8)
                }
            }
            .navigationTitle("Edit Playlist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        save()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onChange(of: selectedPhoto) { _, newItem in
                Task {
                    if let data = try? await newItem?.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        coverImage = image
                    }
                }
            }
            .onAppear {
                name = playlist.name
                description = playlist.playlistDescription
                coverImage = playlist.coverImage
            }
        }
    }
    
    private func save() {
        playlist.name = name.trimmingCharacters(in: .whitespaces)
        playlist.playlistDescription = description
        if let image = coverImage,
           let data = image.jpegData(compressionQuality: 0.8) {
            playlist.coverImageData = data
        }
        try? modelContext.save()
    }
}
