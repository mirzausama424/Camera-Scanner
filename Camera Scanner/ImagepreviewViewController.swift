//
//  ImagepreviewViewController.swift
//  Camera Scanner
//
//  Created by Macbook on 10/08/2025.
//

import UIKit

class ImagepreviewViewController: UIViewController {
    
    @IBOutlet weak var imageview: UIImageView!
    var image: UIImage?

    override func viewDidLoad() {
        super.viewDidLoad()
        imageview.image = image
        // Do any additional setup after loading the view.
    }
    
    @IBAction func cancelBtn(_ sender: Any) {
        dismiss(animated: true, completion: nil)
    }
    

}
