#[allow(lint(public_entry))]
module music_nft::music_token;

use std::string::{Self, String};
use sui::display;
use sui::event;
use sui::package;
use sui::url::{Self, Url};

// NFT struct
public struct MusicNFT has key, store {
    id: UID,
    name: String,
    artist: String,
    album: String,
    genre: String,
    duration: u64,
    release_year: u64,
    music_url: Url,
    cover_art_url: Url,
    description: String,
    track_number: u8,
    royalty_percentage: u16,
    creator: address,
}

/// One-Time-Witness for the publisher
public struct MUSIC_TOKEN has drop {}

/// Capability for minting music NFTs (controls who can mint)
public struct MintCap has key, store {
    id: UID,
    /// Maximum number of NFTs that can be minted
    max_supply: u64,
    /// Current number of minted NFTs
    minted_count: u64,
}

// ===== Events =====

public struct MusicNFTMinted has copy, drop {
    /// The Object ID of the NFT
    object_id: ID,
    /// The creator of the NFT
    creator: address,
    /// Name of the song
    name: String,
    /// Artist name
    artist: String,
    /// Minted to address
    minted_to: address,
}

public struct MusicNFTTransferred has copy, drop {
    object_id: ID,
    from: address,
    to: address,
}

public struct MusicNFTBurned has copy, drop {
    object_id: ID,
    burned_by: address,
}

/// Initialize the module with display standard and mint capability
fun init(otw: MUSIC_TOKEN, ctx: &mut TxContext) {
    let publisher = package::claim(otw, ctx);
    let keys = vector[
        b"name".to_string(),
        b"description".to_string(),
        b"image_url".to_string(),
        b"animation_url".to_string(),
        b"project_url".to_string(),
        b"creator".to_string(),
    ];

    let values = vector[
        b"{name} by {artist}".to_string(),
        b"{description}".to_string(),
        b"{cover_art_url}".to_string(),
        b"{music_url}".to_string(),
        b"https://yourmusic.platform".to_string(),
        b"{artist}".to_string(),
    ];

    // Create display object for proper NFT visualization
    let mut display = display::new_with_fields<MusicNFT>(
        &publisher,
        keys,
        values,
        ctx,
    );
    display.update_version();

    // Create mint capability with max supply of 10,000 NFTs
    let mint_cap = MintCap {
        id: object::new(ctx),
        max_supply: 10000,
        minted_count: 0,
    };

    // Transfer display and mint cap to deployer
    transfer::public_transfer(display, ctx.sender());
    transfer::public_transfer(mint_cap, ctx.sender());

    // Get publisher for display
    transfer::public_transfer(publisher, ctx.sender());
}

// ===== Public view functions =====

/// Get the NFT's name
public fun name(nft: &MusicNFT): &String {
    &nft.name
}

/// Get the NFT's artist
public fun artist(nft: &MusicNFT): &String {
    &nft.artist
}

/// Get the NFT's album
public fun album(nft: &MusicNFT): &String {
    &nft.album
}

/// Get the NFT's genre
public fun genre(nft: &MusicNFT): &String {
    &nft.genre
}

/// Get the NFT's duration
public fun duration(nft: &MusicNFT): u64 {
    nft.duration
}

/// Get the NFT's release year
public fun release_year(nft: &MusicNFT): u64 {
    nft.release_year
}

/// Get the NFT's music URL
public fun music_url(nft: &MusicNFT): &Url {
    &nft.music_url
}

/// Get the NFT's cover art URL
public fun cover_art_url(nft: &MusicNFT): &Url {
    &nft.cover_art_url
}

/// Get the NFT's description
public fun description(nft: &MusicNFT): &String {
    &nft.description
}

/// Get the NFT's track number
public fun track_number(nft: &MusicNFT): u8 {
    nft.track_number
}

/// Get the NFT's royalty percentage
public fun royalty_percentage(nft: &MusicNFT): u16 {
    nft.royalty_percentage
}

/// Get the NFT's creator address
public fun creator(nft: &MusicNFT): address {
    nft.creator
}

/// Get mint capability info
public fun mint_cap_info(cap: &MintCap): (u64, u64) {
    (cap.max_supply, cap.minted_count)
}

// ===== Minting functions =====

/// Mint a new music NFT (requires MintCap)
public fun mint_music_nft(
    mint_cap: &mut MintCap,
    name: vector<u8>,
    artist: vector<u8>,
    album: vector<u8>,
    genre: vector<u8>,
    duration: u64,
    release_year: u64,
    music_url: vector<u8>,
    cover_art_url: vector<u8>,
    description: vector<u8>,
    track_number: u8,
    royalty_percentage: u16,
    recipient: address,
    ctx: &mut TxContext,
): ID {
    // Check if we haven't exceeded max supply
    assert!(mint_cap.minted_count < mint_cap.max_supply, EMaxSupplyReached);

    // Validate royalty percentage (max 10% = 1000 basis points)
    assert!(royalty_percentage <= 1000, EInvalidRoyaltyPercentage);

    // Increment minted count
    mint_cap.minted_count = mint_cap.minted_count + 1;

    let nft = MusicNFT {
        id: object::new(ctx),
        name: string::utf8(name),
        artist: string::utf8(artist),
        album: string::utf8(album),
        genre: string::utf8(genre),
        duration,
        release_year,
        music_url: url::new_unsafe_from_bytes(music_url),
        cover_art_url: url::new_unsafe_from_bytes(cover_art_url),
        description: string::utf8(description),
        track_number,
        royalty_percentage,
        creator: ctx.sender(),
    };

    let nft_id = object::id(&nft);

    // Emit minting event
    event::emit(MusicNFTMinted {
        object_id: nft_id,
        creator: ctx.sender(),
        name: nft.name,
        artist: nft.artist,
        minted_to: recipient,
    });

    // Transfer NFT to recipient
    transfer::public_transfer(nft, recipient);

    nft_id
}

/// Mint music NFT to sender (convenience function)
public fun mint_to_sender(
    mint_cap: &mut MintCap,
    name: vector<u8>,
    artist: vector<u8>,
    album: vector<u8>,
    genre: vector<u8>,
    duration: u64,
    release_year: u64,
    music_url: vector<u8>,
    cover_art_url: vector<u8>,
    description: vector<u8>,
    track_number: u8,
    royalty_percentage: u16,
    ctx: &mut TxContext,
): ID {
    mint_music_nft(
        mint_cap,
        name,
        artist,
        album,
        genre,
        duration,
        release_year,
        music_url,
        cover_art_url,
        description,
        track_number,
        royalty_percentage,
        ctx.sender(),
        ctx,
    )
}

// ===== Transfer and management functions =====

/// Transfer NFT to another address
public fun transfer_music_nft(nft: MusicNFT, recipient: address, ctx: &mut TxContext) {
    let nft_id = object::id(&nft);

    event::emit(MusicNFTTransferred {
        object_id: nft_id,
        from: ctx.sender(),
        to: recipient,
    });

    transfer::public_transfer(nft, recipient);
}

/// Update the description of the music NFT (only owner can do this)
public fun update_description(
    nft: &mut MusicNFT,
    new_description: vector<u8>,
    _ctx: &mut TxContext,
) {
    nft.description = string::utf8(new_description);
}

/// Update the music URL (e.g., if moving to a different IPFS gateway)
public fun update_music_url(nft: &mut MusicNFT, new_music_url: vector<u8>, _ctx: &mut TxContext) {
    nft.music_url = url::new_unsafe_from_bytes(new_music_url);
}

/// Update the cover art URL
public fun update_cover_art_url(
    nft: &mut MusicNFT,
    new_cover_art_url: vector<u8>,
    _ctx: &mut TxContext,
) {
    nft.cover_art_url = url::new_unsafe_from_bytes(new_cover_art_url);
}

/// Burn/destroy the NFT permanently
public fun burn_music_nft(nft: MusicNFT, ctx: &mut TxContext) {
    let nft_id = object::id(&nft);

    event::emit(MusicNFTBurned {
        object_id: nft_id,
        burned_by: ctx.sender(),
    });

    let MusicNFT {
        id,
        name: _,
        artist: _,
        album: _,
        genre: _,
        duration: _,
        release_year: _,
        music_url: _,
        cover_art_url: _,
        description: _,
        track_number: _,
        royalty_percentage: _,
        creator: _,
    } = nft;

    object::delete(id);
}

/// Transfer mint capability to another address
public fun transfer_mint_cap(mint_cap: MintCap, recipient: address, _ctx: &mut TxContext) {
    transfer::public_transfer(mint_cap, recipient);
}

// ===== Error constants =====

/// Error when trying to mint beyond max supply
const EMaxSupplyReached: u64 = 1;

/// Error when royalty percentage is invalid (over 10%)
const EInvalidRoyaltyPercentage: u64 = 2;

// ===== Entry functions for easier interaction =====

/// Entry function to mint music NFT
entry fun mint_music_nft_entry(
    mint_cap: &mut MintCap,
    name: vector<u8>,
    artist: vector<u8>,
    album: vector<u8>,
    genre: vector<u8>,
    duration: u64,
    release_year: u64,
    music_url: vector<u8>,
    cover_art_url: vector<u8>,
    description: vector<u8>,
    track_number: u8,
    royalty_percentage: u16,
    recipient: address,
    ctx: &mut TxContext,
) {
    mint_music_nft(
        mint_cap,
        name,
        artist,
        album,
        genre,
        duration,
        release_year,
        music_url,
        cover_art_url,
        description,
        track_number,
        royalty_percentage,
        recipient,
        ctx,
    );
}

/// Entry function to transfer music NFT
public entry fun transfer_music_nft_entry(nft: MusicNFT, recipient: address, ctx: &mut TxContext) {
    transfer_music_nft(nft, recipient, ctx);
}

/// Entry function to burn music NFT
public entry fun burn_music_nft_entry(nft: MusicNFT, ctx: &mut TxContext) {
    burn_music_nft(nft, ctx);
}

// ===== Test-only functions =====

#[test_only]
/// Test-only init function for unit tests
public fun test_init(otw: MUSIC_TOKEN, ctx: &mut TxContext) {
    init(otw, ctx)
}
