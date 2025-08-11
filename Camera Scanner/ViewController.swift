//
//  ViewController.swift
//  Camera Scanner
//
//  Created by Macbook on 10/08/2025.
//

import UIKit

class ViewController: UIViewController {

    override func viewDidLoad() {
        super.viewDidLoad()
        // Do any additional setup after loading the view.
    }

    
    @IBAction func qrCodebtn(_ sender: Any) {
        let vc = (storyboard?.instantiateViewController(identifier: "QRCodeScannerViewController"))!as QRCodeScannerViewController
        navigationController?.pushViewController(vc, animated: true)
    }
    
    @IBAction func dcoumentScanbtn(_ sender: Any) {
        let vc = (storyboard?.instantiateViewController(identifier: "DocumentScannerViewController"))!as DocumentScannerViewController
        navigationController?.pushViewController(vc, animated: true)
        
    }
    @IBAction func idCardScanbtn(_ sender: Any) {
        let vc = (storyboard?.instantiateViewController(identifier: "IdCardViewController"))!as IdCardViewController
        navigationController?.pushViewController(vc, animated: true)
    }
    
}

