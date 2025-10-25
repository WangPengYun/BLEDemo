//
//  BLETools.swift
//  BLEDemo
//
//  Created by 王瘦子 on 2025/10/25.
//

import Foundation
import CoreBluetooth

public final class BLETools: NSObject, BLEProtocol {
    private var central: CBCentralManager!
    private var peripheral: CBPeripheral?
    
    private let serviceUUID: CBUUID
    private let writeUUID: CBUUID?
    private let notifyUUID: CBUUID?
    
    public var onState: ((CBManagerState) -> Void)?
    public var onDiscover: ((CBPeripheral, NSNumber) -> Void)?
    public var onConnect: ((CBPeripheral) -> Void)?
    public var onReady: ((CBService, [CBCharacteristic]) -> Void)?
    public var onNotifyData: ((Data) -> Void)?
    public var onError: ((Error) -> Void)?
    
    public var onDisconnect: ((CBPeripheral, Error?) -> Void)?
    public var onServices: ((CBPeripheral, [CBService]) -> Void)?
    public var onCharacteristics: ((CBPeripheral, CBService, [CBCharacteristic]) -> Void)?
    public var onValueUpdate: ((CBPeripheral, CBCharacteristic, Data?) -> Void)?
    public var onWrite: ((CBPeripheral, CBCharacteristic, Error?) -> Void)?
    public var scanOptions: [String: Any]? = [CBCentralManagerScanOptionAllowDuplicatesKey: false]
    
    public private(set) var discovered: [(CBPeripheral, NSNumber)] = []
    public var connectedPeripheral: CBPeripheral? { peripheral }
    
    public init(serviceUUID: String, writeUUID: String? = nil, notifyUUID: String? = nil) {
        self.serviceUUID = CBUUID(string: serviceUUID)
        self.writeUUID = writeUUID.map(CBUUID.init(string:))
        self.notifyUUID = notifyUUID.map(CBUUID.init(string:))
        super.init()
        self.central = CBCentralManager(delegate: self, queue: .main)
    }
    
    public func startScanning() {
        guard central.state == .poweredOn else { return }
        let services = [serviceUUID]
        central.scanForPeripherals(withServices: services, options: scanOptions)
    }
    
    public func stopScanning() {
        central.stopScan()
    }
    
    public func connect(to p: CBPeripheral) {
        stopScanning()
        peripheral = p
        central.connect(p, options: nil)
    }
    
    public func disconnect() {
        if let p = peripheral {
            central.cancelPeripheralConnection(p)
            peripheral = nil
        }
    }
    
    public func write(_ data: Data, withResponse: Bool = true) {
        guard let p = peripheral,
        let s = p.services?.first(where: { $0.uuid == serviceUUID }),
        let wUUID = writeUUID,
        let ch = s.characteristics?.first(where: { $0.uuid == wUUID })
        else { return }
        p.writeValue(data, for: ch, type: withResponse ? .withResponse : .withoutResponse)
        onWrite?(p, ch, nil)
    }
    
    public func write(_ data: Data, to characteristic: CBCharacteristic, withResponse: Bool) {
        guard let p = peripheral else { return }
        p.writeValue(data, for: characteristic, type: withResponse ? .withResponse : .withoutResponse)
        onWrite?(p, characteristic, nil)
    }
    
    public func read(characteristic uuid: CBUUID) {
        guard let p = peripheral,
              let s = p.services?.first(where: { $0.uuid == serviceUUID }),
              let ch = s.characteristics?.first(where: { $0.uuid == uuid })
        else { return }
        p.readValue(for: ch)
    }
    
    public func setNotify(_ enable: Bool, for uuid: CBUUID) {
        guard let p = peripheral,
              let s = p.services?.first(where: { $0.uuid == serviceUUID }),
              let ch = s.characteristics?.first(where: { $0.uuid == uuid })
        else { return }
        p.setNotifyValue(enable, for: ch)
    }
    
    public func stopAll() {
        stopScanning()
        disconnect()
    }
}

extension BLETools: CBCentralManagerDelegate, CBPeripheralDelegate {
    public func centralManagerDidUpdateState(_ central: CBCentralManager) {
        onState?(central.state)
        if central.state == .poweredOn {
            startScanning()
        }
    }
    
    public func centralManager(_ central: CBCentralManager, didDiscover p: CBPeripheral, advertisementData: [String : Any], rssi RSSI: NSNumber) {
        onDiscover?(p, RSSI)
        discovered.append((p, RSSI))
        stopScanning()
        peripheral = p
        central.connect(p, options: nil)
    }
    
    public func centralManager(_ central: CBCentralManager, didConnect p: CBPeripheral) {
        onConnect?(p)
        p.delegate = self
        p.discoverServices([serviceUUID])
    }
    
    public func peripheral(_ p: CBPeripheral, didDiscoverServices error: Error?) {
        if let error {
            onError?(error)
            return
        }
        let services = p.services ?? []
        onServices?(p, services)
        guard let s = services.first(where: { $0.uuid == serviceUUID }) else { return }
        var chUUIDs: [CBUUID] = []
        if let w = writeUUID {
            chUUIDs.append(w)
        }
        if let n = notifyUUID {
            chUUIDs.append(n)
        }
        p.discoverCharacteristics(chUUIDs.isEmpty ? nil : chUUIDs, for: s)
    }
    
    public func peripheral(_ p: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        if let error {
            onError?(error)
            return
        }
        let chs = service.characteristics ?? []
        onCharacteristics?(p, service, chs)
        onReady?(service, chs)
        if let nUUID = notifyUUID, let notify = chs.first(where: { $0.uuid == nUUID }) {
            p.setNotifyValue(true, for: notify)
        }
    }
    
    public func peripheral(_ p: CBPeripheral, didUpdateValueFor c: CBCharacteristic, error: Error?) {
        if let error {
            onError?(error)
            return
        }
        onValueUpdate?(p, c, c.value)
        if let v = c.value {
            onNotifyData?(v)
        }
    }
    
    public func peripheral(_ p: CBPeripheral, didWriteValueFor c: CBCharacteristic, error: Error?) {
        onWrite?(p, c, error)
    }
    
    public func centralManager(_ central: CBCentralManager, didFailToConnect p: CBPeripheral, error: Error?) {
        if let error {
            onError?(error)
        }
    }
    
    public func centralManager(_ central: CBCentralManager, didDisconnectPeripheral p: CBPeripheral, error: Error?) {
        onDisconnect?(p, error)
        if let error {
            onError?(error)
        }
    }
    
}
