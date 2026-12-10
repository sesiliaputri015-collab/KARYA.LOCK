// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title KaryaLockRegistry
 * @dev Decentralized Creative Vault, Timestamped IP Proof (ERC-721), & Direct Royalty Licensing
 * @notice Proyek Akhir UAS Blockchain - S1 Sistem Informasi Universitas Pancasakti Tegal
 */
contract KaryaLockRegistry is ERC721, Ownable {
    enum LicenseTier {
        Personal,
        Commercial
    }

    struct Artwork {
        uint256 id;
        address payable creator;
        string title;
        string category;
        string ipfsCid;
        string metadataCid;
        uint256 personalPriceWei;
        uint256 commercialPriceWei;
        uint256 createdAt;
        uint256 totalLicensesSold;
        bool isLicensingOpen;
    }

    struct LicenseRecord {
        uint256 licenseId;
        uint256 artworkId;
        address licensee;
        LicenseTier tier;
        uint256 amountPaidWei;
        uint256 purchasedAt;
    }

    uint256 public artworkCount;
    uint256 public licenseCount;
    uint256 public platformFeeBps = 250; // 2.5% fee operasional platform (250 basis points)
    uint256 public accumulatedPlatformFees;

    mapping(uint256 => Artwork) private artworks;
    mapping(address => uint256) public pendingRoyalties;
    mapping(uint256 => LicenseRecord) private licenseRecords;
    mapping(uint256 => uint256[]) private artworkLicenseIds;
    mapping(address => mapping(uint256 => bool)) public hasPersonalLicense;
    mapping(address => mapping(uint256 => bool)) public hasCommercialLicense;

    uint256[] private allArtworkIds;

    // Reentrancy mutex guard tambahan di samping Checks-Effects-Interactions
    uint256 private _locked = 1;

    event ArtworkRegistered(
        uint256 indexed artworkId,
        address indexed creator,
        string title,
        string ipfsCid,
        uint256 personalPriceWei,
        uint256 commercialPriceWei,
        uint256 timestamp
    );

    event LicensePurchased(
        uint256 indexed licenseId,
        uint256 indexed artworkId,
        address indexed buyer,
        LicenseTier tier,
        uint256 amountPaidWei,
        uint256 timestamp
    );

    event LicensingStatusUpdated(uint256 indexed artworkId, bool isLicensingOpen);
    event RoyaltyClaimed(address indexed creator, uint256 amountWei, uint256 timestamp);
    event PlatformFeeUpdated(uint256 newFeeBps);

    error UnauthorizedCreator();
    error InvalidArtworkId(uint256 artworkId);
    error InvalidInput(string reason);
    error LicensingClosed(uint256 artworkId);
    error InsufficientPayment(uint256 requiredWei, uint256 sentWei);
    error NoRoyaltyToClaim();
    error TransferFailed();
    error ReentrantCall();

    modifier nonReentrant() {
        if (_locked != 1) revert ReentrantCall();
        _locked = 2;
        _;
        _locked = 1;
    }

    modifier onlyCreator(uint256 _artworkId) {
        if (_artworkId == 0 || _artworkId > artworkCount) revert InvalidArtworkId(_artworkId);
        if (artworks[_artworkId].creator != msg.sender) revert UnauthorizedCreator();
        _;
    }

    modifier validArtwork(uint256 _artworkId) {
        if (_artworkId == 0 || _artworkId > artworkCount) revert InvalidArtworkId(_artworkId);
        _;
    }

    constructor() ERC721("KaryaLock Certificate", "KLOCK") Ownable(msg.sender) {}

    function registerArtwork(
        string calldata _title,
        string calldata _category,
        string calldata _ipfsCid,
        string calldata _metadataCid,
        uint256 _personalPriceWei,
        uint256 _commercialPriceWei
    ) external returns (uint256) {
        if (bytes(_title).length == 0) revert InvalidInput("Judul karya wajib diisi");
        if (bytes(_ipfsCid).length == 0) revert InvalidInput("CID berkas IPFS wajib diisi");
        if (_personalPriceWei == 0 || _commercialPriceWei == 0) {
            revert InvalidInput("Harga lisensi harus lebih dari 0 wei");
        }

        artworkCount += 1;
        uint256 newId = artworkCount;

        artworks[newId] = Artwork({
            id: newId,
            creator: payable(msg.sender),
            title: _title,
            category: _category,
            ipfsCid: _ipfsCid,
            metadataCid: _metadataCid,
            personalPriceWei: _personalPriceWei,
            commercialPriceWei: _commercialPriceWei,
            createdAt: block.timestamp,
            totalLicensesSold: 0,
            isLicensingOpen: true
        });

        allArtworkIds.push(newId);
        _safeMint(msg.sender, newId);

        emit ArtworkRegistered(
            newId,
            msg.sender,
            _title,
            _ipfsCid,
            _personalPriceWei,
            _commercialPriceWei,
            block.timestamp
        );

        return newId;
    }

    function setLicensingStatus(uint256 _artworkId, bool _isOpen) external onlyCreator(_artworkId) {
        artworks[_artworkId].isLicensingOpen = _isOpen;
        emit LicensingStatusUpdated(_artworkId, _isOpen);
    }

    function purchaseLicense(uint256 _artworkId, LicenseTier _tier)
        external
        payable
        nonReentrant
        validArtwork(_artworkId)
        returns (uint256)
    {
        Artwork storage art = artworks[_artworkId];
        if (!art.isLicensingOpen) revert LicensingClosed(_artworkId);

        uint256 requiredPrice = (_tier == LicenseTier.Commercial)
            ? art.commercialPriceWei
            : art.personalPriceWei;

        if (msg.value < requiredPrice) {
            revert InsufficientPayment(requiredPrice, msg.value);
        }

        art.totalLicensesSold += 1;
        licenseCount += 1;
        uint256 newLicenseId = licenseCount;

        uint256 feeAmount = (requiredPrice * platformFeeBps) / 10000;
        uint256 creatorShare = requiredPrice - feeAmount;

        pendingRoyalties[art.creator] += creatorShare;
        accumulatedPlatformFees += feeAmount;
        artworkLicenseIds[_artworkId].push(newLicenseId);

        if (_tier == LicenseTier.Commercial) {
            hasCommercialLicense[msg.sender][_artworkId] = true;
        } else {
            hasPersonalLicense[msg.sender][_artworkId] = true;
        }

        licenseRecords[newLicenseId] = LicenseRecord({
            licenseId: newLicenseId,
            artworkId: _artworkId,
            licensee: msg.sender,
            tier: _tier,
            amountPaidWei: requiredPrice,
            purchasedAt: block.timestamp
        });

        emit LicensePurchased(
            newLicenseId,
            _artworkId,
            msg.sender,
            _tier,
            requiredPrice,
            block.timestamp
        );

        uint256 excess = msg.value - requiredPrice;
        if (excess > 0) {
            (bool refunded, ) = payable(msg.sender).call{value: excess}("");
            if (!refunded) revert TransferFailed();
        }

        return newLicenseId;
    }

    function claimRoyalty() external nonReentrant {
        uint256 amount = pendingRoyalties[msg.sender];
        if (amount == 0) revert NoRoyaltyToClaim();

        pendingRoyalties[msg.sender] = 0;

        (bool sent, ) = payable(msg.sender).call{value: amount}("");
        if (!sent) revert TransferFailed();

        emit RoyaltyClaimed(msg.sender, amount, block.timestamp);
    }

    function setPlatformFeeBps(uint256 _newFeeBps) external onlyOwner {
        if (_newFeeBps > 1000) revert InvalidInput("Fee maksimal 10% (1000 bps)");
        platformFeeBps = _newFeeBps;
        emit PlatformFeeUpdated(_newFeeBps);
    }

    function withdrawPlatformFees() external onlyOwner nonReentrant {
        uint256 amount = accumulatedPlatformFees;
        if (amount == 0) revert NoRoyaltyToClaim();

        accumulatedPlatformFees = 0;
        (bool sent, ) = payable(owner()).call{value: amount}("");
        if (!sent) revert TransferFailed();
    }

    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        _requireOwned(tokenId);
        string memory metaCid = artworks[tokenId].metadataCid;
        string memory targetCid = bytes(metaCid).length > 0 ? metaCid : artworks[tokenId].ipfsCid;
        return string(abi.encodePacked("ipfs://", targetCid));
    }

    function getArtwork(uint256 _artworkId)
        external
        view
        validArtwork(_artworkId)
        returns (Artwork memory)
    {
        return artworks[_artworkId];
    }

    function getAllArtworkIds() external view returns (uint256[] memory) {
        return allArtworkIds;
    }

    function getArtworkLicenseIds(uint256 _artworkId)
        external
        view
        validArtwork(_artworkId)
        returns (uint256[] memory)
    {
        return artworkLicenseIds[_artworkId];
    }

    function getLicenseRecord(uint256 _licenseId)
        external
        view
        returns (LicenseRecord memory)
    {
        return licenseRecords[_licenseId];
    }
}
