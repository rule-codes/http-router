#if Multipart && Form
    extension HTTP.Router.Laws {
        public static func rebuilds<Upload: HTTP.Body.Multipart.Upload>(_ upload: Upload) -> Bool {
            Upload(values: upload.values, files: upload.files).map { $0.files == upload.files } ?? false
        }
    }
#endif
