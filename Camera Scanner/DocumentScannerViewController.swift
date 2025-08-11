//
//  DocumentScannerViewController.swift
//  Camera Scanner
//
//  Created by Macbook on 10/08/2025.
//

import UIKit
import VisionKit
import AVFoundation
import Vision


class DocumentScannerViewController: UIViewController,AVCaptureVideoDataOutputSampleBufferDelegate  {
    
    // MARK: - Camera Properties
      private var captureSession: AVCaptureSession!
      private var videoPreviewLayer: AVCaptureVideoPreviewLayer!
      private var videoOutput: AVCaptureVideoDataOutput!
    
    private var scannedpages:[UIImage] = []
    var isbatchmood : Bool = false
    
    
    @IBOutlet weak var documentScanview: UIView!
    
    
    @IBOutlet weak var collectionview: UICollectionView!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        collectionview.dataSource = self
        collectionview.delegate = self
        setupcamera()
    }

    
    private func setupcamera(){
        
        captureSession = AVCaptureSession()
        captureSession.sessionPreset = .photo
        
        guard let camera = AVCaptureDevice.default(for: .video) else {
            print("No camera Found")
            return
        }
        do {
            let input = try AVCaptureDeviceInput(device: camera)
            if captureSession.canAddInput(input){
                captureSession.addInput(input)
            }
            videoOutput = AVCaptureVideoDataOutput()
            videoOutput.setSampleBufferDelegate(self, queue: DispatchQueue(label: "Camera Queue"))
            
            if captureSession.canAddOutput(videoOutput) {
                captureSession.addOutput(videoOutput)
            }

            videoPreviewLayer = AVCaptureVideoPreviewLayer(session: captureSession)
            videoPreviewLayer.videoGravity = .resizeAspectFill
            videoPreviewLayer.frame = documentScanview.bounds
            documentScanview.layer.addSublayer(videoPreviewLayer)
            
            captureSession.startRunning()
            
        } catch  {
            print("Camera error:\(error)")
        }
        
    }

    @IBAction func image(_ sender: Any) {
        guard let connection = videoOutput.connection(with: .video) else { return }
               connection.videoOrientation = .portrait
               
               videoOutput.setSampleBufferDelegate(self, queue: DispatchQueue(label: "captureQueue"))
           }
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
           videoOutput.setSampleBufferDelegate(nil, queue: nil)
           
           if let image = imageFromSampleBuffer(sampleBuffer) {
               let correctedImage = detectAndCorrectDocument(in: image)
               DispatchQueue.main.async {
                self.scannedpages.append(correctedImage ?? image)
                   
                   if self.isbatchmood {
                       print("✅ Page added for batch scanning")
                   } else {
                       self.showPreview(image: correctedImage ?? image)
                   }
               }
           }
       }
    // MARK: - Convert SampleBuffer to UIImage
     private func imageFromSampleBuffer(_ sampleBuffer: CMSampleBuffer) -> UIImage? {
         guard let imageBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return nil }
         let ciImage = CIImage(cvPixelBuffer: imageBuffer)
         let context = CIContext()
         if let cgImage = context.createCGImage(ciImage, from: ciImage.extent) {
             return UIImage(cgImage: cgImage)
         }
         return nil
     }
    private func detectAndCorrectDocument(in image: UIImage) -> UIImage? {
          guard let ciImage = CIImage(image: image) else { return nil }
          
          let request = VNDetectRectanglesRequest()
          request.maximumObservations = 1
          request.minimumConfidence = 0.8
          
          let handler = VNImageRequestHandler(ciImage: ciImage, options: [:])
          try? handler.perform([request])
          
          if let result = request.results?.first as? VNRectangleObservation {
              let correctedImage = applyPerspectiveCorrection(to: ciImage, with: result)
              return correctedImage
          }
          
          return image
      }
      
      private func applyPerspectiveCorrection(to ciImage: CIImage, with observation: VNRectangleObservation) -> UIImage? {
          let transform = CIFilter(name: "CIPerspectiveCorrection")!
          transform.setValue(ciImage, forKey: kCIInputImageKey)
          transform.setValue(CIVector(cgPoint: observation.topLeft), forKey: "inputTopLeft")
          transform.setValue(CIVector(cgPoint: observation.topRight), forKey: "inputTopRight")
          transform.setValue(CIVector(cgPoint: observation.bottomLeft), forKey: "inputBottomLeft")
          transform.setValue(CIVector(cgPoint: observation.bottomRight), forKey: "inputBottomRight")
          
          let context = CIContext()
          if let output = transform.outputImage,
             let cgImage = context.createCGImage(output, from: output.extent) {
              return UIImage(cgImage: cgImage)
          }
          return nil
      }
    func showPreview(image: UIImage) {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        if let previewVC = storyboard.instantiateViewController(withIdentifier: "ImagepreviewViewController") as? ImagepreviewViewController {
            previewVC.image = image
            previewVC.modalPresentationStyle = .fullScreen
            present(previewVC, animated: true)
        }
    }

    @IBAction func doneBtn(_ sender: Any) {
        guard !scannedpages.isEmpty else {
            print("No scanned images to convert")
            return
        }
        
        // Convert images to PDF data
        guard let pdfData = createPDFData(from: scannedpages) else {
            print("Failed to create PDF data")
            return
        }
        
        // Save PDF to a temporary file
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("ScannedDocument.pdf")
        do {
            try pdfData.write(to: tempURL)
        } catch {
            print("Failed to write PDF file: \(error)")
            return
        }
        
        // Present share sheet to share the PDF file
        let activityVC = UIActivityViewController(activityItems: [tempURL], applicationActivities: nil)
        activityVC.popoverPresentationController?.sourceView = self.view // for iPad
        present(activityVC, animated: true)
    }

    // Helper: Create PDF data from array of UIImages
    private func createPDFData(from images: [UIImage]) -> Data? {
        let pdfData = NSMutableData()
        let pdfConsumer = CGDataConsumer(data: pdfData as CFMutableData)!
        var mediaBox = CGRect.zero
        
        // Create PDF context
        guard let pdfContext = CGContext(consumer: pdfConsumer, mediaBox: &mediaBox, nil) else {
            return nil
        }
        
        for image in images {
            let pageRect = CGRect(x: 0, y: 0, width: image.size.width, height: image.size.height)
            mediaBox = pageRect
            pdfContext.beginPage(mediaBox: &mediaBox)
            
            // Draw image on PDF page
            if let cgImage = image.cgImage {
                pdfContext.draw(cgImage, in: pageRect)
            }
            pdfContext.endPage()
        }
        
        pdfContext.closePDF()
        return pdfData as Data
    }

}


extension DocumentScannerViewController: UICollectionViewDataSource, UICollectionViewDelegate {
    
    // MARK: - Number of items in section
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        // Returns how many images we have scanned
        return scannedpages.count
    }
    
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "Cell", for: indexPath) as! CollectionViewCell

       
        cell.collectionviewImage.image = scannedpages[indexPath.item]

        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let selectedImage = scannedpages[indexPath.item]
        
        // Create the preview view controller
        let previewVC = ImagepreviewViewController()
        previewVC.image = selectedImage
        previewVC.modalPresentationStyle = .fullScreen
        
        // Present the preview
        present(previewVC, animated: true, completion: nil)
    }
}
