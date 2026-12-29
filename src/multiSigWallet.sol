// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract MultiSigWallet {
    event Deposit(address indexed sender, uint256 amount);
    event SubmitTransaction(uint256 indexed txIndex, address indexed to, uint256 value, bytes data);
    event ConfirmTransaction(address indexed owner, uint256 indexed txIndex);
    event RevokeConfirmation(address indexed owner, uint256 indexed txIndex);
    event ExecuteTransaction(uint256 indexed txIndex);
    event OnwerAdded(address indexed owner);
    event OnwerRemoved(address indexed owner);
    event ThresholdChanged(uint256 indexed newThreshold);

    struct Transaction {
        address to;
        uint256 value;
        bytes data;
        bool executed;
        uint256 numConfirmations;
    }

    address[] public owners;
    mapping(address => bool) public isOwner;
    uint256 public numConfirmationsRequired;

    Transaction[] public transactions;
    mapping(uint256 => mapping(address => bool)) public isConfirmed;

    modifier onlyOwner() {
        require(isOwner[msg.sender], "Not an owner");
        _;
    }

    modifier txExists(uint256 _txIndex) {
        require(_txIndex < transactions.length, "Transaction does not exist");
        _;
    }

    modifier notExecuted(uint256 _txIndex) {
        require(!transactions[_txIndex].executed, "Transaction already executed");
        _;
    }

    modifier notConfirmed(uint256 _txIndex) {
        require(!isConfirmed[_txIndex][msg.sender], "Transaction already confirmed");
        _;
    }

    constructor(address[] memory _owners, uint256 _numConfirmationsRequired) {
        require(_owners.length > 0, "Owners required");
        require(
            _numConfirmationsRequired > 0 && _numConfirmationsRequired <= _owners.length,
            "Invalid number of required confirmations"
        );
        for (uint256 i = 0; i < _owners.length; i++) {
            address owner = _owners[i];
            require(owner != address(0), "Invalid owner");
            require(!isOwner[owner], "Owner not unique");

            isOwner[owner] = true;
            owners.push(owner);
        }
        numConfirmationsRequired = _numConfirmationsRequired;
    }

    function addOwner(address newOwner) public onlyOwner {
        require(newOwner != address(0), "Invalid owner");
        require(!isOwner[newOwner], "Owner already exists");
        isOwner[newOwner] = true;
        owners.push(newOwner);
        emit OnwerAdded(newOwner);
    }

    function removeOwner(address owner) public onlyOwner {
        require(isOwner[owner], "Owner not found");
        require(owners.length - 1 >= numConfirmationsRequired, "Cannot remove last owner");
        isOwner[owner] = false;
        for (uint256 i = 0; i < owners.length; i++) {
            if (owners[i] == owner) {
                owners[i] = owners[owners.length - 1];
                owners.pop();
                break;
            }
        }
        emit OnwerRemoved(owner);
    }

    function changeThreshold(uint256 newThreshold) public onlyOwner {
        require(newThreshold > 0 && newThreshold <= owners.length, "Invalid threshold");
        numConfirmationsRequired = newThreshold;
        emit ThresholdChanged(newThreshold);
    }

    function submitTransaction(address to, uint256 value, bytes memory data) public onlyOwner {
        uint256 txIndex = transactions.length;
        transactions.push(Transaction({to: to, value: value, data: data, executed: false, numConfirmations: 0}));
        emit SubmitTransaction(txIndex, to, value, data);
    }

    function getTransaction(uint256 txIndex)
        public
        view
        txExists(txIndex)
        returns (address to, uint256 value, bytes memory data, bool executed, uint256 numConfirmations)
    {
        Transaction storage transaction = transactions[txIndex];
        return (transaction.to, transaction.value, transaction.data, transaction.executed, transaction.numConfirmations);
    }

    function getTransactionCount() public view returns (uint256) {
        return transactions.length;
    }

    function confirmTransaction(uint256 txIndex)
        public
        txExists(txIndex)
        notExecuted(txIndex)
        notConfirmed(txIndex)
        onlyOwner
    {
        Transaction storage transaction = transactions[txIndex];
        isConfirmed[txIndex][msg.sender] = true;
        transaction.numConfirmations++;
        emit ConfirmTransaction(msg.sender, txIndex);
    }

    function revokeConfirmation(uint256 txIndex) public txExists(txIndex) notExecuted(txIndex) onlyOwner {
        Transaction storage transaction = transactions[txIndex];
        require(isConfirmed[txIndex][msg.sender], "Transaction not confirmed");
        isConfirmed[txIndex][msg.sender] = false;
        transaction.numConfirmations--;
        emit RevokeConfirmation(msg.sender, txIndex);
    }

    function executeTransaction(uint256 txIndex) public txExists(txIndex) notExecuted(txIndex) onlyOwner {
        Transaction storage transaction = transactions[txIndex];
        require(transaction.numConfirmations >= numConfirmationsRequired, "Not enough confirmations");
        transaction.executed = true;
        (bool success,) = transaction.to.call{value: transaction.value}(transaction.data);
        require(success, "Transaction execution failed");
        emit ExecuteTransaction(txIndex);
    }

    function getOwners() public view returns (address[] memory) {
        return owners;
    }

    function getThreshold() public view returns (uint256) {
        return numConfirmationsRequired;
    }

    function getOwnersCount() public view returns (uint256) {
        return owners.length;
    }

    function isTransactionConfirmed(uint256 txIndex, address owner) public view txExists(txIndex) returns (bool) {
        return isConfirmed[txIndex][owner];
    }

    function getConfirmationsCount(uint256 txIndex) public view txExists(txIndex) returns (uint256) {
        return transactions[txIndex].numConfirmations;
    }

    function canExecute(uint256 txIndex) public view txExists(txIndex) returns (bool) {
        Transaction storage transaction = transactions[txIndex];
        return transaction.numConfirmations >= numConfirmationsRequired && !transaction.executed;
    }

    receive() external payable {
        if (msg.value > 0) {
            emit Deposit(msg.sender, msg.value);
        }
    }

    fallback() external payable {
        if (msg.value > 0) {
            emit Deposit(msg.sender, msg.value);
        }
    }

    function getBalance() public view returns (uint256) {
        return address(this).balance;
    }
}
