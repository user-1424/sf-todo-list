//
//  ViewController.swift
//  ToDoList
//
//  Created by Сергей Яковлев on 22.09.2025.
//

import UIKit
import AudioToolbox

class ViewController: UIViewController {
    
    var model = Model()
    
    var tableView = UITableView()
    
    var dataSource: TableViewDiffableDataSource!
    
    var placeholderItemIdentifier: UUID!
    
    var emptyItemIdentifier: UUID!
    
    var editItemIdentifier: UUID!  /// Редактируемый в настоящее время элемент.
    
    var keyboardFrame: CGRect = .zero
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        tableView.frame = view.bounds
        tableView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        
        tableView.rowHeight = UITableView.automaticDimension
        tableView.separatorStyle = .none
        tableView.backgroundColor = .clear
        tableView.allowsSelection = false
        tableView.delegate = self
        tableView.dragInteractionEnabled = true
        tableView.dragDelegate = self
        tableView.register(TableViewCell.self, forCellReuseIdentifier: "TableViewCell")
        view.addSubview(tableView)
        
        let tapGestureRecognizer = UITapGestureRecognizer()
        tapGestureRecognizer.addTarget(self, action: #selector(tap))
        tableView.addGestureRecognizer(tapGestureRecognizer)
        
        dataSource = TableViewDiffableDataSource(tableView: tableView, cellProvider: { tableView, indexPath, itemIdentifier in
            let cell = tableView.dequeueReusableCell(withIdentifier: "TableViewCell") as! TableViewCell
            if let index = self.model.itemIndex(itemIdentifier) {
                let item = self.model.item(at: index)
                cell.isChecked = item.isDone
                cell.text = item.text
            } else {
                cell.isChecked = false
                cell.text = (itemIdentifier == self.emptyItemIdentifier) ? " " : ""  /// Временно присваиваем пробел во избежание бага с constraints.
            }
            cell.placeholderText = (itemIdentifier == self.placeholderItemIdentifier) ? "Новое дело…" : ""
            cell.delegate = self
            return cell
        })
        dataSource.viewController = self
        var snapshot = dataSource.snapshot()
        snapshot.appendSections([0])  /// Все ячейки находятся в одной секции.
        snapshot.appendItems(model.itemIdentifiers)
        placeholderItemIdentifier = UUID()
        snapshot.appendItems([placeholderItemIdentifier])  /// Placeholder-ячейка «Новое дело…» располагается в конце списка.
        dataSource.apply(snapshot, animatingDifferences: false)
        
        keyboardFrame = UIScreen.main.bounds
        keyboardFrame.origin.y = keyboardFrame.size.height
        keyboardFrame.size.height = 0
        
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillShow), name: UIResponder.keyboardWillShowNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillHide), name: UIResponder.keyboardWillHideNotification, object: nil)
    }
    
    @objc func tap() {
        view.endEditing(true)
    }
    
    func cellContainingFirstResponder() -> TableViewCell? {
        for number in 0..<tableView.numberOfRows(inSection: 0) {
            if let cell = tableView.cellForRow(at: IndexPath(row: number, section: 0)) as? TableViewCell {  /// Эта функция возвращает nil для ячеек не в кеше, однако, начиная с iOS 15, ячейка, содержащая first responder, всегда находится в кеше.
                if cell.textView.isFirstResponder { return cell }
            }
        }
        return nil
    }
    
    func overlaps(for cell: UITableViewCell) -> (safeAreaOverlap: CGFloat, keyboardOverlap: CGFloat) {
        let safeAreaFrame = tableView.convert(tableView.bounds.inset(by: tableView.safeAreaInsets), to: (view.window?.screen.coordinateSpace as? UICoordinateSpace)!)
        let cellFrame = cell.convert(cell.bounds, to: (view.window?.screen.coordinateSpace as? UICoordinateSpace)!)
        let safeAreaOverlap = safeAreaFrame.minY - cellFrame.minY
        let keyboardOverlap = cellFrame.maxY - keyboardFrame.minY
        return (safeAreaOverlap, keyboardOverlap)
    }
    
    @objc func keyboardWillShow(_ notification: Notification) {  /// UITableView автоматически скроллит ячейку, содержащую first responder, чтобы её не перекрывала клавиатура, однако это происходит с задержкой, поэтому мы пишем собственную функцию, реализующую скроллинг синхронно с анимацией клавиатуры (написал ответ на эту тему здесь: https://stackoverflow.com/a/79774459/118721 ).
        guard
            let userInfo = notification.userInfo,
            let keyboardFrame = userInfo[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect,
            let animationDuration = userInfo[UIResponder.keyboardAnimationDurationUserInfoKey] as? TimeInterval,
            let animationCurveRawValue = userInfo[UIResponder.keyboardAnimationCurveUserInfoKey] as? UInt
        else { return }
        let animationOptionsRawValue = animationCurveRawValue << 16  /// Значение 16 взято из интернета.
        let animationOptions = UIView.AnimationOptions(rawValue: animationOptionsRawValue)
        
        var frame = view.bounds
        frame.size.height -= keyboardFrame.height
        tableView.frame = frame
        
        self.keyboardFrame = keyboardFrame
        
        guard let cell = cellContainingFirstResponder() else { return }
        let (safeAreaOverlap, keyboardOverlap) = overlaps(for: cell)
        let shift = keyboardOverlap > 0 ? keyboardOverlap : (safeAreaOverlap > 0 ? -safeAreaOverlap : 0)
        UIView.animate(withDuration: animationDuration, delay: 0, options: [animationOptions], animations: {
            self.tableView.contentOffset.y += shift
        })
    }
    
    @objc func keyboardWillHide(_ notification: Notification) {
        tableView.frame = view.bounds
        
        keyboardFrame = UIScreen.main.bounds
        keyboardFrame.origin.y = keyboardFrame.size.height
        keyboardFrame.size.height = 0
    }

}

class TableViewDiffableDataSource: UITableViewDiffableDataSource<Int, UUID> {

    weak var viewController: ViewController!
    
    override func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool {
        let itemIdentifier = itemIdentifier(for: indexPath)!
        return itemIdentifier != viewController.emptyItemIdentifier && itemIdentifier != viewController.placeholderItemIdentifier
    }
    
    override func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        if editingStyle == .delete {
            viewController.model.removeItem(at: indexPath.row)
            
            var snapshot = snapshot()
            snapshot.deleteItems([itemIdentifier(for: indexPath)!])
            apply(snapshot)
        }
    }
    
    override func tableView(_ tableView: UITableView, canMoveRowAt indexPath: IndexPath) -> Bool {
        let itemIdentifier = itemIdentifier(for: indexPath)
        return itemIdentifier != viewController.emptyItemIdentifier && itemIdentifier != viewController.placeholderItemIdentifier
    }
    
    override func tableView(_ tableView: UITableView, moveRowAt sourceIndexPath: IndexPath, to destinationIndexPath: IndexPath) {
        if sourceIndexPath == destinationIndexPath { return }
        viewController.model.moveItem(at: sourceIndexPath.row, to: destinationIndexPath.row)
    }
    
}

extension ViewController: UITableViewDelegate {
    
    func tableView(_ tableView: UITableView, titleForDeleteConfirmationButtonForRowAt indexPath: IndexPath) -> String? {
        "Удалить"
    }
    
}

extension ViewController: UITableViewDragDelegate {
    
    func tableView(_ tableView: UITableView, itemsForBeginning session: any UIDragSession, at indexPath: IndexPath) -> [UIDragItem] {
        UIImpactFeedbackGenerator().impactOccurred(intensity: 1.0)
        AudioServicesPlaySystemSound(1105)  /// Звук длинного нажатия найти не удалось, так что использую этот.
        return []
    }
    
}

extension ViewController: TableViewCellDelegate {
    
    func tableViewCellDidTapCheckmark(_ tableViewCell: TableViewCell) {
        tableViewCell.isChecked.toggle()
        
        let itemIdentifier = dataSource.itemIdentifier(for: tableView.indexPath(for: tableViewCell)!)!
        if let index = model.itemIndex(itemIdentifier) {  /// Если ячейка есть в модели, состояние галочки сохраняется в модель.
            var item = model.item(at: index)
            item.isDone = tableViewCell.isChecked
            model.updateItem(item, at: index)
        }
        
        UIImpactFeedbackGenerator().impactOccurred(intensity: 0.75)
    }
    
    func tableViewCellDidStartEditingTextView(_ tableViewCell: TableViewCell) {
        editItemIdentifier = dataSource.itemIdentifier(for: tableView.indexPath(for: tableViewCell)!)!
          /// indexPath(for:) возвращает nil для ячейки не на экране, даже если она содержит first responder (по-видимому, баг в UIKit, так как, начиная с iOS 15, ячейка, содержащая first responder, всегда находится в кеше), поэтому запоминаем соответствующий itemIdentifier (необходим для работы следующей функции)
    }
    
    func tableViewCellDidStopEditingTextView(_ tableViewCell: TableViewCell) {
        if editItemIdentifier == emptyItemIdentifier {  /// Окончание редактирования пустой ячейки убирает её.
            var snapshot = dataSource.snapshot()
            snapshot.deleteItems([emptyItemIdentifier])
            dataSource.apply(snapshot)
            
            emptyItemIdentifier = nil
        }
        editItemIdentifier = nil
    }
    
    func tableViewCellDidEditTextView(_ tableViewCell: TableViewCell) {
        tableView.performBatchUpdates(nil)  /// Без этого трюка высота ячейки не изменяется при изменении количества строк в UITextView.
        let itemIdentifier = dataSource.itemIdentifier(for: tableView.indexPath(for: tableViewCell)!)!
        
        if tableViewCell.text != "" {
            if let index = model.itemIndex(itemIdentifier) {  /// Если ячейка есть в модели, её текущее состояние сохраняется в модель.

                var item = model.item(at: index)
                item.isDone = tableViewCell.isChecked
                item.text = tableViewCell.text
                model.updateItem(item, at: model.itemIndex(itemIdentifier)!)
                
            } else {  /// Если в пустую ячейку ввели текст, она сохраняется в модель и перестаёт быть пустой ячейкой. Если в placeholder-ячейку «Новое дело…» ввели текст, она сохраняется в модель и перестаёт быть placeholder-ячейкой, а снизу от неё появляется новая placeholder-ячейка.
                
                let newItem = Item(identifier: itemIdentifier, isDone: tableViewCell.isChecked, text: tableViewCell.text)
                let index = dataSource.snapshot().indexOfItem(itemIdentifier)!
                model.insertItem(newItem, at: index)

                if itemIdentifier == emptyItemIdentifier {
                    emptyItemIdentifier = nil
                }
                
                if itemIdentifier == placeholderItemIdentifier {
                    tableViewCell.placeholderText = ""
                    placeholderItemIdentifier = nil
                    
                    placeholderItemIdentifier = UUID()
                    var snapshot = dataSource.snapshot()
                    snapshot.insertItems([placeholderItemIdentifier], afterItem: itemIdentifier)
                    dataSource.apply(snapshot)
                }
                
            }
        } else {
            
            let index = dataSource.snapshot().indexOfItem(itemIdentifier)!
            let placeholderIndex = dataSource.snapshot().indexOfItem(placeholderItemIdentifier)!
            if index == placeholderIndex - 1 {  /// Если в ячейке перед placeholder-ячейкой «Новое дело…» стёрли весь текст, она убирается из модели и превращается в placeholder-ячейку, а placeholder-ячейка снизу удаляется.
                
                var snapshot = dataSource.snapshot()
                snapshot.deleteItems([placeholderItemIdentifier])
                dataSource.apply(snapshot)

                tableViewCell.placeholderText = "Новое дело…"
                placeholderItemIdentifier = itemIdentifier
                
            } else {  /// Если в любой другой ячейке стёрли весь текст, она убирается из модели и превращается в пустую ячейку.
                
                emptyItemIdentifier = itemIdentifier
                
            }

            model.removeItem(at: model.itemIndex(itemIdentifier)!)
            
        }
    }
    
    func tableViewCellDidTapEnterKey(_ tableViewCell: TableViewCell) {
        let (safeAreaOverlap, keyboardOverlap) = overlaps(for: tableViewCell)
        let indexPath = tableView.indexPath(for: tableViewCell)!
        let nextIndexPath = IndexPath(row: indexPath.row + 1, section: 0)
        let itemIdentifier = dataSource.itemIdentifier(for: indexPath)!
        
        if itemIdentifier != emptyItemIdentifier && itemIdentifier != placeholderItemIdentifier {  /// Если Return нажали не в пустой ячейке и не в placeholder-ячейке «Новое дело…» …
            
            let index = dataSource.snapshot().indexOfItem(itemIdentifier)!
            let placeholderIndex = dataSource.snapshot().indexOfItem(placeholderItemIdentifier)!
            if index < placeholderIndex - 1 {  /// Если Return нажали не в ячейке перед placeholder-ячейкой «Новое дело…», то добавляем пустую ячейку.
                emptyItemIdentifier = UUID()
                var snapshot = dataSource.snapshot()
                snapshot.insertItems([emptyItemIdentifier], afterItem: itemIdentifier)
                dataSource.apply(snapshot)
            }
            
            if safeAreaOverlap > 0 || keyboardOverlap >= 0 {
                tableView.scrollToRow(at: nextIndexPath, at: .none, animated: false)  /// Эту функцию необходимо вызвать *после* apply(), чтобы cellForRow(at:) вернула корректную следующую ячейку (а не nil или некорректную ячейку). Условие в if необходимо, так как без него scrollToRow(at:at:animated:) делает небольшие, но заметные скроллы, даже если ячейка присутствует на экране и ничем не перекрыта (по-видимому, баг в UIKit).
            }
            
            let nextCell = tableView.cellForRow(at: nextIndexPath) as! TableViewCell
            
            if index < placeholderIndex - 1 {  /// Если Return нажали не в ячейке перед placeholder-ячейкой «Новое дело…», то убираем пробел, установленный в cellProvider’е.
                nextCell.text = ""
            }
            
            nextCell.textView.becomeFirstResponder()  /// Устанавливаем курсор в текстовое поле пустой ячейки или placeholder-ячейки «Новое дело…».
            
        } else {  /// Если Return нажали в пустой ячейке или в placeholder-ячейке «Новое дело…», то скроллим ячейку так, чтобы её было видно.
            
            if safeAreaOverlap > 0 || keyboardOverlap > 0 {
                tableView.scrollToRow(at: indexPath, at: .none, animated: false)
            }
            
        }
    }
    
}
