//
//  BLEProtocol.swift
//  BLEDemo
//
//  Created by 王瘦子 on 2025/10/25.
//

import Foundation
import CoreBluetooth

public protocol BLEProtocol {
    
    var onState: ((CBManagerState) -> Void)? { get set }
    var onDiscover: ((CBPeripheral, NSNumber) -> Void)? { get set }
    var onConnect: ((CBPeripheral) -> Void)? { get set }
    var onDisconnect: ((CBPeripheral, Error?) -> Void)? { get set }
    var onServices: ((CBPeripheral, [CBService]) -> Void)? { get set }
    var onCharacteristics: ((CBPeripheral, CBService, [CBCharacteristic]) -> Void)? { get set }
    var onValueUpdate: ((CBPeripheral, CBCharacteristic, Data?) -> Void)? { get set }
    var onWrite: ((CBPeripheral, CBCharacteristic, Error?) -> Void)? { get set }
    
    var discovered: [(CBPeripheral, NSNumber)] { get }
    var connectedPeripheral: CBPeripheral? { get }
    
    func startScanning()
    func stopScanning()
    func connect(to peripheral: CBPeripheral)
    func disconnect()
    func write(_ data: Data, to characteristic: CBCharacteristic, withResponse: Bool)
    func read(characteristic: CBUUID)
    func setNotify(_ enable: Bool, for characteristic: CBUUID)
    func stopAll()
}


public protocol BLEL2CAPProtocol {
    
}
